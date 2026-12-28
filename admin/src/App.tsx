import { useEffect, useState } from 'react';
import { GoogleAuthProvider, signInWithPopup, signOut, onAuthStateChanged, type User } from 'firebase/auth';
import { doc, getDoc, setDoc, serverTimestamp } from 'firebase/firestore';

import { loadSavedConfig, saveConfig, initFirebase, getAuthInstance, getDb, type FirebaseConfig } from './lib/firebase';
import { ConfigForm } from './components/ConfigForm';
import { Dashboard } from './pages/Dashboard';

export default function App() {
  const [config, setConfig] = useState<FirebaseConfig | null>(loadSavedConfig());
  const [ready, setReady] = useState(false);
  const [user, setUser] = useState<User | null>(null);
  const [isAdmin, setIsAdmin] = useState(false);
  const [authLoading, setAuthLoading] = useState(true);
  const [message, setMessage] = useState<string>('');

  useEffect(() => {
    if (config) {
      try {
        initFirebase(config);
        setReady(true);
      } catch (e) {
        setMessage(String(e));
      }
    }
  }, [config]);

  useEffect(() => {
    if (!ready) return;
    const auth = getAuthInstance();
    if (!auth) return;
    const unsub = onAuthStateChanged(auth, async (u) => {
      setUser(u);
      if (u) {
        const db = getDb();
        if (db) {
          const snap = await getDoc(doc(db, 'admins', u.uid));
          setIsAdmin(snap.exists());
        }
      } else {
        setIsAdmin(false);
      }
      setAuthLoading(false);
    });
    return () => {
      unsub();
    };
  }, [ready]);

  const handleSaveConfig = (c: FirebaseConfig) => {
    saveConfig(c);
    setConfig(c);
    setMessage('');
  };

  const handleSignIn = async () => {
    const auth = getAuthInstance();
    if (!auth) return;
    try {
      const cred = await signInWithPopup(auth, new GoogleAuthProvider());
      setUser(cred.user);
      const db = getDb();
      if (db && cred.user) {
        const snap = await getDoc(doc(db, 'admins', cred.user.uid));
        setIsAdmin(snap.exists());
      }
    } catch (e) {
      setMessage(String(e));
    }
  };

  const handleSignOut = async () => {
    const auth = getAuthInstance();
    if (!auth) return;
    await signOut(auth);
  };

  const handleClaimAdmin = async () => {
    const auth = getAuthInstance();
    const db = getDb();
    const u = auth?.currentUser;
    if (!auth || !db || !u) return;
    const email = u.email?.toLowerCase() ?? '';
    if (email !== 'razlansree@gmail.com') {
      setMessage('Only the admin Gmail can claim admin.');
      return;
    }
    try {
      await setDoc(doc(db, 'admins', u.uid), {
        email: u.email,
        name: u.displayName || 'Admin',
        active: true,
        createdAt: serverTimestamp(),
      }, { merge: true });
      const snap = await getDoc(doc(db, 'admins', u.uid));
      setIsAdmin(snap.exists());
      setMessage('Admin claimed.');
    } catch (e) {
      setMessage(String(e));
    }
  };

  if (!config || !ready) {
    return (
      <div className="container">
        <h1>Kerala Local Workers Admin</h1>
        <p>Paste your Firebase web config. It is saved in this browser only.</p>
        {message && <p className="error">{message}</p>}
        <ConfigForm onSave={handleSaveConfig} />
      </div>
    );
  }

  if (authLoading) {
    return <div className="container">Loading...</div>;
  }

  if (!user) {
    return (
      <div className="container">
        <h1>Kerala Local Workers Admin</h1>
        {message && <p className="error">{message}</p>}
        <button onClick={handleSignIn}>Sign in with Google</button>
      </div>
    );
  }

  if (!isAdmin) {
    return (
      <div className="container">
        <h1>Kerala Local Workers Admin</h1>
        <p>Signed in as {user.email}.</p>
        {message && <p className="error">{message}</p>}
        <button onClick={handleClaimAdmin}>Claim admin</button>
        <button onClick={handleSignOut}>Sign out</button>
      </div>
    );
  }

  return (
    <div className="container">
      <div className="row" style={{ justifyContent: 'space-between', alignItems: 'center' }}>
        <h1>Kerala Local Workers Admin</h1>
        <div className="row">
          <span className="small">{user.email}</span>
          <button onClick={handleSignOut}>Sign out</button>
        </div>
      </div>
      {message && <p className="success">{message}</p>}
      <Dashboard setMessage={setMessage} />
    </div>
  );
}