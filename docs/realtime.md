# Adding a live event

Live messages use Socket.IO. The browser sends an event, the backend checks it, and then
sends an event to the connected browsers.

Event names are `topic:action`, such as `message:send`.

## 1. Backend: receive it

Add a method to a gateway, such as `backend/src/realtime/realtime.gateway.ts`. Start with
`unknown` and check the data, because a browser can send anything:

```ts
@SubscribeMessage('message:send')
handleMessage(@MessageBody() text: unknown): { ok: boolean } {
  if (typeof text !== 'string' || text.trim() === '') return { ok: false };
  this.server.emit('message:new', text);
  return { ok: true };
}
```

`server.emit` sends to **every** connected browser. The returned value goes only to the sender.

A new gateway must be listed in the `providers` of a module that `AppModule` imports.

## 2. Frontend: send and listen

Import the shared `socket` from `frontend/src/realtime/socket.ts`. Never call `io()` again,
because that can open a second connection. Listen inside `useEffect` and stop listening in its
cleanup. See `frontend/src/realtime/LiveTest.tsx` for a full example.

## 3. Test it

- Backend: `backend/test/realtime.e2e-spec.ts`, including invalid data
- Browser: `tests/e2e/realtime.spec.ts`, with the Docker stack running

## Current limits

- The server doesn't know which user is connected, so don't send private data yet.
- `LiveTest` opens and closes the connection itself. When several screens need it, move that
  to the app layout, so leaving one screen doesn't disconnect the others.