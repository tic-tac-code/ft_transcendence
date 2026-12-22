import { useEffect, useState, type FormEvent } from 'react';
import { socket } from './socket';

export function LiveTest() {
  const [connected, setConnected] = useState(false);
  const [messages, setMessages] = useState<string[]>([]);
  const [draft, setDraft] = useState('');

  useEffect(() => {
    const onConnect = () => setConnected(true);
    const onDisconnect = () => setConnected(false);
    const onMessage = (text: string) => setMessages((old) => [...old, text]);

    socket.on('connect', onConnect);
    socket.on('disconnect', onDisconnect);
    socket.on('message:new', onMessage);
    socket.connect();

    return () => {
      socket.off('connect', onConnect);
      socket.off('disconnect', onDisconnect);
      socket.off('message:new', onMessage);
      socket.disconnect();
    };
  }, []);

  function send(event: FormEvent) {
    event.preventDefault();
    socket.emit('message:send', draft);
    setDraft('');
  }

  return (
    <>
      <h1 className="text-3xl font-bold tracking-tight">Live test</h1>
      <p className="mt-4">{connected ? 'Connected' : 'Not connected'}</p>
      <form onSubmit={send} className="mt-4 flex gap-2">
        <label htmlFor="message" className="sr-only">
          Message
        </label>
        <input
          id="message"
          value={draft}
          onChange={(event) => setDraft(event.target.value)}
          maxLength={150}
          className="rounded border border-slate-300 px-3 py-2"
        />
        <button type="submit" className="rounded bg-indigo-600 px-3 py-2 text-white">
          Send
        </button>
      </form>
      <ul aria-live="polite" className="mt-4 space-y-1">
        {messages.map((text, i) => (
          <li key={i}>{text}</li>
        ))}
      </ul>
    </>
  );
}
