import { NextResponse } from 'next/server';

export const runtime = 'nodejs';
export const dynamic = 'force-dynamic';

/**
 * Liveness, plus the commit this container was built from.
 *
 * Coolify reports a container "running" while it serves month-old code, so the
 * commit is the only thing that can prove a deploy actually happened.
 * `lwp-deploy stamps` compares this to origin/main.
 *
 * Nothing links here and it names no user; a health body is where operator
 * detail is allowed to live.
 */
export async function GET() {
  return NextResponse.json(
    { ok: true, commit: process.env.SOURCE_COMMIT || 'unknown' },
    { status: 200, headers: { 'cache-control': 'no-store' } },
  );
}
