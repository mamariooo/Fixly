// Supabase Edge Function: storage-auth
// Verifies Firebase Authentication ID tokens before issuing short-lived
// signed upload/read URLs or deleting files in the private bucket.
//
// Deploy with:
//   supabase functions deploy storage-auth --no-verify-jwt
// Required Edge Function Secrets:
//   SUPABASE_URL
//   SUPABASE_SERVICE_ROLE_KEY   (server-side ONLY - NEVER put in Flutter .env!)
//   FIREBASE_PROJECT_ID         (e.g. fixlyproject-ee762)
//   SUPABASE_PRIVATE_BUCKET     (default: fixly-private)
// Optional:
//   FIREBASE_WEB_API_KEY        (to call Firestore REST for admin docs)
// @ts-nocheck
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { createRemoteJWKSet, jwtVerify } from "https://esm.sh/jose@5";

const FIREBASE_PROJECT_ID =
  Deno.env.get("FIREBASE_PROJECT_ID") ?? "fixlyproject-ee762";
const PRIVATE_BUCKET =
  Deno.env.get("SUPABASE_PRIVATE_BUCKET") ?? "fixly-private";
const FIREBASE_WEB_API_KEY = Deno.env.get("FIREBASE_WEB_API_KEY") ?? "";

const JWKS = createRemoteJWKSet(
  new URL(
    "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com",
  ),
);

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type, x-firebase-token",
};

async function verifyFirebaseToken(token: string) {
  const { payload } = await jwtVerify(token, JWKS, {
    issuer: `https://securetoken.google.com/${FIREBASE_PROJECT_ID}`,
    audience: FIREBASE_PROJECT_ID,
  });
  if (!payload.sub) {
    throw new Error("Missing subject in Firebase token");
  }
  return payload;
}

/** Align with Flutter UserRepository.isVerifiedAdmin:
 *  1) Custom claims admin/role
 *  2) Firestore admins/{uid} with active == true
 *  3) Firestore users/{uid} role == admin && accountStatus == active
 */
async function isVerifiedAdmin(
  claims: Record<string, unknown>,
  uid: string,
  idToken: string,
): Promise<boolean> {
  if (claims.admin === true || claims.role === "admin") {
    return true;
  }

  if (!FIREBASE_WEB_API_KEY) {
    // Without API key we can only trust custom claims.
    return false;
  }

  const base =
    `https://firestore.googleapis.com/v1/projects/${FIREBASE_PROJECT_ID}/databases/(default)/documents`;

  try {
    const adminRes = await fetch(`${base}/admins/${uid}`, {
      headers: { Authorization: `Bearer ${idToken}` },
    });
    if (adminRes.ok) {
      const doc = await adminRes.json();
      const active = doc?.fields?.active?.booleanValue === true;
      if (active) return true;
    }
  } catch (_) {
    // continue to users doc
  }

  try {
    const userRes = await fetch(`${base}/users/${uid}`, {
      headers: { Authorization: `Bearer ${idToken}` },
    });
    if (userRes.ok) {
      const doc = await userRes.json();
      const role = doc?.fields?.role?.stringValue;
      const status = doc?.fields?.accountStatus?.stringValue;
      if (role === "admin" && status === "active") return true;
    }
  } catch (_) {
    // ignore
  }

  return false;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const firebaseToken = req.headers.get("x-firebase-token")?.trim();
    if (!firebaseToken) {
      return new Response(
        JSON.stringify({ error: "Missing x-firebase-token header" }),
        {
          status: 401,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    const claims = await verifyFirebaseToken(firebaseToken);
    const uid = String(claims.sub);
    const isAdmin = await isVerifiedAdmin(
      claims as Record<string, unknown>,
      uid,
      firebaseToken,
    );

    const body = await req.json();
    const action = String(body.action ?? "");
    const bucket = String(body.bucket ?? PRIVATE_BUCKET);
    const path = String(body.path ?? "").replace(/^\/+/, "");

    if (bucket !== PRIVATE_BUCKET) {
      return new Response(
        JSON.stringify({
          error: "Invalid bucket for private storage operation",
        }),
        {
          status: 403,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    if (!path || path.includes("..")) {
      return new Response(JSON.stringify({ error: "Invalid storage path" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const expectedPrefix = `technician-documents/${uid}/`;
    const isOwner = path.startsWith(expectedPrefix);

    const supabaseAdmin = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    );

    if (action === "sign-upload") {
      if (!isOwner) {
        return new Response(
          JSON.stringify({
            error: "Users may only upload to their own folder",
          }),
          {
            status: 403,
            headers: { ...corsHeaders, "Content-Type": "application/json" },
          },
        );
      }
      const { data, error } = await supabaseAdmin.storage
        .from(bucket)
        .createSignedUploadUrl(path);
      if (error || !data) {
        return new Response(
          JSON.stringify({
            error: error?.message ?? "Failed to create signed upload URL",
          }),
          {
            status: 400,
            headers: { ...corsHeaders, "Content-Type": "application/json" },
          },
        );
      }
      return new Response(
        JSON.stringify({ signedUrl: data.signedUrl, path: data.path }),
        {
          status: 200,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    if (action === "sign-read") {
      if (!isOwner && !isAdmin) {
        return new Response(
          JSON.stringify({
            error: "Forbidden: only document owner or admin can read",
          }),
          {
            status: 403,
            headers: { ...corsHeaders, "Content-Type": "application/json" },
          },
        );
      }
      const { data, error } = await supabaseAdmin.storage
        .from(bucket)
        .createSignedUrl(path, 300); // 5 minutes
      if (error || !data) {
        return new Response(
          JSON.stringify({
            error: error?.message ?? "Failed to create signed read URL",
          }),
          {
            status: 400,
            headers: { ...corsHeaders, "Content-Type": "application/json" },
          },
        );
      }
      return new Response(JSON.stringify({ signedUrl: data.signedUrl }), {
        status: 200,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    if (action === "delete") {
      if (!isOwner && !isAdmin) {
        return new Response(JSON.stringify({ error: "Forbidden" }), {
          status: 403,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }
      const { error } = await supabaseAdmin.storage.from(bucket).remove([path]);
      if (error) {
        return new Response(JSON.stringify({ error: error.message }), {
          status: 400,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }
      return new Response(JSON.stringify({ deleted: true }), {
        status: 200,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    return new Response(JSON.stringify({ error: "Unknown action" }), {
      status: 400,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (err) {
    return new Response(
      JSON.stringify({
        error: err instanceof Error ? err.message : "Unauthorized",
      }),
      {
        status: 401,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  }
});
