// Configure a Pages service binding named LOBBIES to volleyo-lobbies.
export async function onRequestPost({request, env}) {
  if (!env.LOBBIES) return Response.json({error:'Online rooms are not configured yet.'}, {status:503});
  const origin = request.headers.get('Origin');
  if (origin && origin !== new URL(request.url).origin)
    return Response.json({error:'Invalid origin.'}, {status:403});
  return env.LOBBIES.fetch(new Request('https://lobbies.internal/room', request));
}
