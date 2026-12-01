/**
 * Resolves a `?next=` value against our origin and returns it only if it stays there.
 *
 * A prefix check lets "/\evil.com" through (browsers read the backslash as a slash).
 * "/.//evil.com" resolves same-origin with pathname "//evil.com". That is harmless in a route
 * handler's absolute Location, but Next writes a proxy's same-origin Location as a relative URL,
 * and "//evil.com" is protocol-relative. Collapsing the leading slashes makes the returned URL
 * safe to redirect to from either, and its pathname + search safe for router.replace().
 */
export function safeNextUrl(raw: string | null, base: string, fallback: string): URL {
  const home = new URL(fallback, base);
  if (!raw) return home;
  try {
    const next = new URL(raw, base);
    if (next.origin !== home.origin) return home;
    next.pathname = next.pathname.replace(/^\/+/, "/");
    return next;
  } catch {
    // Unparseable, e.g. "http://[": a 500 on /login would be worse than the fallback.
    return home;
  }
}
