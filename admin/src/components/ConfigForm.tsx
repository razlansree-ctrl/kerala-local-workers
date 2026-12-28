import { useState } from 'react';
import type { FirebaseConfig } from '../lib/firebase';

export function ConfigForm({ onSave }: { onSave: (c: FirebaseConfig) => void }) {
  const [text, setText] = useState('');

  const submit = () => {
    try {
      const parsed = JSON.parse(text) as FirebaseConfig;
      if (!parsed.apiKey || !parsed.authDomain || !parsed.projectId || !parsed.appId) {
        throw new Error('Missing required fields');
      }
      onSave(parsed);
    } catch (e) {
      alert('Invalid config JSON: ' + String(e));
    }
  };

  return (
    <div className="card">
      <textarea rows={10} value={text} onChange={(e) => setText(e.target.value)} placeholder='{"apiKey":"...","authDomain":"...","projectId":"...","appId":"..."}' />
      <div style={{ marginTop: 8 }}>
        <button onClick={submit}>Save config</button>
      </div>
    </div>
  );
}