import { useEffect, useState } from 'react';
import {
  collection, doc, getDocs, setDoc, updateDoc, deleteDoc, addDoc, serverTimestamp, GeoPoint, query, orderBy, limit, writeBatch,
} from 'firebase/firestore';
import { getDb, getAuthInstance } from '../lib/firebase';

import categoriesData from '../data/categories.json';
import districtsData from '../data/districts.json';
import localitiesData from '../data/localities.json';

type Tab = 'dashboard' | 'workers' | 'customers' | 'categories' | 'districts' | 'localities' | 'jobs' | 'enquiries' | 'complaints' | 'reviews' | 'admins' | 'logs' | 'reports' | 'import';

export function Dashboard({ setMessage }: { setMessage: (s: string) => void }) {
  const [tab, setTab] = useState<Tab>('dashboard');
  const [loading, setLoading] = useState(false);
  const [workers, setWorkers] = useState<any[]>([]);
  const [users, setUsers] = useState<any[]>([]);
  const [customers, setCustomers] = useState<any[]>([]);
  const [categories, setCategories] = useState<any[]>([]);
  const [districts, setDistricts] = useState<any[]>([]);
  const [localities, setLocalities] = useState<any[]>([]);
  const [jobs, setJobs] = useState<any[]>([]);
  const [enquiries, setEnquiries] = useState<any[]>([]);
  const [complaints, setComplaints] = useState<any[]>([]);
  const [reviews, setReviews] = useState<any[]>([]);
  const [admins, setAdmins] = useState<any[]>([]);
  const [logs, setLogs] = useState<any[]>([]);
  const [importJson, setImportJson] = useState('');

  const loadAll = async () => {
    const db = getDb();
    if (!db) return;
    setLoading(true);
    try {
      const [w, u, c, cat, dist, loc, j, e, comp, rev, adm, lg] = await Promise.all([
        getDocs(collection(db, 'workers')),
        getDocs(collection(db, 'users')),
        getDocs(collection(db, 'customers')),
        getDocs(collection(db, 'categories')),
        getDocs(collection(db, 'districts')),
        getDocs(collection(db, 'localities')),
        getDocs(collection(db, 'jobRequests')),
        getDocs(collection(db, 'enquiries')),
        getDocs(collection(db, 'complaints')),
        getDocs(collection(db, 'reviews')),
        getDocs(collection(db, 'admins')),
        getDocs(query(collection(db, 'adminLogs'), orderBy('createdAt', 'desc'), limit(50))),
      ]);
      setWorkers(w.docs.map((d) => ({ id: d.id, ...d.data() })));
      setUsers(u.docs.map((d) => ({ id: d.id, ...d.data() })));
      setCustomers(c.docs.map((d) => ({ id: d.id, ...d.data() })));
      setCategories(cat.docs.map((d) => ({ id: d.id, ...d.data() })));
      setDistricts(dist.docs.map((d) => ({ id: d.id, ...d.data() })));
      setLocalities(loc.docs.map((d) => ({ id: d.id, ...d.data() })));
      setJobs(j.docs.map((d) => ({ id: d.id, ...d.data() })));
      setEnquiries(e.docs.map((d) => ({ id: d.id, ...d.data() })));
      setComplaints(comp.docs.map((d) => ({ id: d.id, ...d.data() })));
      setReviews(rev.docs.map((d) => ({ id: d.id, ...d.data() })));
      setAdmins(adm.docs.map((d) => ({ id: d.id, ...d.data() })));
      setLogs(lg.docs.map((d) => ({ id: d.id, ...d.data() })));
    } catch (e) {
      setMessage(String(e));
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => { loadAll(); }, []);

  const log = async (action: string, targetId: string, details: string) => {
    const db = getDb();
    const uid = getAuthInstance()?.currentUser?.uid;
    if (!db || !uid) return;
    await addDoc(collection(db, 'adminLogs'), {
      adminId: uid, action, targetId, details, createdAt: serverTimestamp(),
    });
  };

  const userBlocked = (uid: string) => users.find((u) => u.id === uid)?.blocked === true;

  const setWorkerStatus = async (id: string, status: string) => {
    const db = getDb();
    if (!db) return;
    try {
      await updateDoc(doc(db, 'workers', id), { status, updatedAt: serverTimestamp() });
      await log('set_worker_status', id, status);
      setMessage('Worker updated.');
      await loadAll();
    } catch (e) { setMessage(String(e)); }
  };

  const setWorkerVerified = async (id: string, verified: boolean) => {
    const db = getDb();
    if (!db) return;
    try {
      await updateDoc(doc(db, 'workers', id), { verified, updatedAt: serverTimestamp() });
      await log('set_worker_verified', id, String(verified));
      setMessage('Worker updated.');
      await loadAll();
    } catch (e) { setMessage(String(e)); }
  };

  const toggleBlockUser = async (uid: string, block: boolean) => {
    const db = getDb();
    if (!db) return;
    try {
      await updateDoc(doc(db, 'users', uid), { blocked: block, updatedAt: serverTimestamp() });
      await log(block ? 'block_user' : 'unblock_user', uid, '');
      setMessage('User updated.');
      await loadAll();
    } catch (e) { setMessage(String(e)); }
  };

  const setComplaintStatus = async (id: string, status: string) => {
    const db = getDb();
    if (!db) return;
    try {
      await updateDoc(doc(db, 'complaints', id), { status });
      await log('set_complaint_status', id, status);
      setMessage('Complaint updated.');
      await loadAll();
    } catch (e) { setMessage(String(e)); }
  };

  const deleteReview = async (id: string) => {
    const db = getDb();
    if (!db) return;
    try {
      await deleteDoc(doc(db, 'reviews', id));
      await log('delete_review', id, '');
      setMessage('Review deleted.');
      await loadAll();
    } catch (e) { setMessage(String(e)); }
  };

  const saveCategory = async (id: string, data: any, isNew: boolean) => {
    const db = getDb();
    if (!db) return;
    try {
      await setDoc(doc(db, 'categories', id), {
        nameEnglish: data.nameEnglish,
        nameMalayalam: data.nameMalayalam,
        icon: data.icon,
        order: Number(data.order || 0),
        active: data.active !== false,
      }, { merge: !isNew });
      await log(isNew ? 'create_category' : 'update_category', id, JSON.stringify(data));
      setMessage('Saved.');
      await loadAll();
    } catch (e) { setMessage(String(e)); }
  };

  const deleteCategory = async (id: string) => {
    const db = getDb();
    if (!db) return;
    try {
      await deleteDoc(doc(db, 'categories', id));
      await log('delete_category', id, '');
      setMessage('Deleted.');
      await loadAll();
    } catch (e) { setMessage(String(e)); }
  };

  const saveDistrict = async (id: string, data: any, isNew: boolean) => {
    const db = getDb();
    if (!db) return;
    try {
      await setDoc(doc(db, 'districts', id), {
        nameEnglish: data.nameEnglish,
        nameMalayalam: data.nameMalayalam,
        geoPoint: new GeoPoint(Number(data.lat), Number(data.lng)),
      }, { merge: !isNew });
      await log(isNew ? 'create_district' : 'update_district', id, JSON.stringify(data));
      setMessage('Saved.');
      await loadAll();
    } catch (e) { setMessage(String(e)); }
  };

  const deleteDistrict = async (id: string) => {
    const db = getDb();
    if (!db) return;
    try {
      await deleteDoc(doc(db, 'districts', id));
      await log('delete_district', id, '');
      setMessage('Deleted.');
      await loadAll();
    } catch (e) { setMessage(String(e)); }
  };

  const saveLocality = async (id: string, data: any, isNew: boolean) => {
    const db = getDb();
    if (!db) return;
    try {
      await setDoc(doc(db, 'localities', id), {
        districtId: data.districtId,
        nameEnglish: data.nameEnglish,
        nameMalayalam: data.nameMalayalam,
        geoPoint: new GeoPoint(Number(data.lat), Number(data.lng)),
      }, { merge: !isNew });
      await log(isNew ? 'create_locality' : 'update_locality', id, JSON.stringify(data));
      setMessage('Saved.');
      await loadAll();
    } catch (e) { setMessage(String(e)); }
  };

  const deleteLocality = async (id: string) => {
    const db = getDb();
    if (!db) return;
    try {
      await deleteDoc(doc(db, 'localities', id));
      await log('delete_locality', id, '');
      setMessage('Deleted.');
      await loadAll();
    } catch (e) { setMessage(String(e)); }
  };

  const loadStarterData = async () => {
    const db = getDb();
    if (!db) return;
    try {
      const check = await getDocs(collection(db, 'categories'));
      if (!check.empty) {
        setMessage('Starter data already exists. Delete first if you want to reload.');
        return;
      }
      const batchWrites: Promise<any>[] = [];
      // Use sequential sets to keep it simple; total < 500.
      for (const c of categoriesData as any[]) {
        batchWrites.push(setDoc(doc(db, 'categories', c.id), {
          nameEnglish: c.nameEnglish,
          nameMalayalam: c.nameMalayalam,
          icon: c.icon,
          order: c.order,
          active: c.active,
        }));
      }
      for (const d of districtsData as any[]) {
        batchWrites.push(setDoc(doc(db, 'districts', d.id), {
          nameEnglish: d.nameEnglish,
          nameMalayalam: d.nameMalayalam,
          geoPoint: new GeoPoint(d.geoPoint.latitude, d.geoPoint.longitude),
        }));
      }
      for (const l of localitiesData as any[]) {
        batchWrites.push(setDoc(doc(db, 'localities', l.id), {
          districtId: l.districtId,
          nameEnglish: l.nameEnglish,
          nameMalayalam: l.nameMalayalam,
          geoPoint: new GeoPoint(l.geoPoint.latitude, l.geoPoint.longitude),
        }));
      }
      await Promise.all(batchWrites);
      await log('load_starter_data', 'reference', `${(categoriesData as any[]).length}+${(districtsData as any[]).length}+${(localitiesData as any[]).length}`);
      setMessage('Starter data loaded.');
      await loadAll();
    } catch (e) { setMessage(String(e)); }
  };

  const geohash = (lat: number, lon: number, precision = 5) => {
    const base32 = '0123456789bcdefghjkmnpqrstvwxyz';
    let latMin = -90, latMax = 90, lonMin = -180, lonMax = 180;
    let idx = 0, bit = 0;
    let even = true;
    const buffer: string[] = [];
    while (buffer.join('').length < precision) {
      if (even) {
        const mid = (lonMin + lonMax) / 2;
        if (lon > mid) { idx = idx * 2 + 1; lonMin = mid; } else { idx = idx * 2; lonMax = mid; }
      } else {
        const mid = (latMin + latMax) / 2;
        if (lat > mid) { idx = idx * 2 + 1; latMin = mid; } else { idx = idx * 2; latMax = mid; }
      }
      even = !even;
      if (++bit === 5) { buffer.push(base32[idx]); bit = 0; idx = 0; }
    }
    return buffer.join('');
  };

  const importWorkers = async () => {
    const db = getDb();
    if (!db) return;
    let rows: any[];
    try { rows = JSON.parse(importJson); } catch (e) { setMessage('Invalid JSON: ' + String(e)); return; }
    if (!Array.isArray(rows)) { setMessage('JSON must be an array of worker objects.'); return; }
    setLoading(true);
    try {
      const chunkSize = 400;
      for (let i = 0; i < rows.length; i += chunkSize) {
        const batch = writeBatch(db);
        for (const r of rows.slice(i, i + chunkSize)) {
          const id = r.id ? String(r.id) : doc(collection(db, 'workers')).id;
          const lat = Number(r.publicLat ?? r.lat ?? 0);
          const lng = Number(r.publicLng ?? r.lng ?? 0);
          const localityId = String(r.localityId ?? '');
          batch.set(doc(db, 'workers', id), {
            userId: id,
            fullName: String(r.fullName ?? ''),
            photoUrl: String(r.photoUrl ?? ''),
            professionId: String(r.professionId ?? ''),
            skills: Array.isArray(r.skills) ? r.skills : [],
            experienceYears: Number(r.experienceYears ?? 0),
            description: String(r.description ?? ''),
            districtId: String(r.districtId ?? ''),
            localityId,
            publicGeoPoint: new GeoPoint(lat, lng),
            publicGeohash: String(r.publicGeohash ?? geohash(lat, lng, 5)),
            workingRadiusKm: Number(r.workingRadiusKm ?? 10),
            serviceAreaIds: Array.isArray(r.serviceAreaIds) ? r.serviceAreaIds : (localityId ? [localityId] : []),
            workPhotoUrls: Array.isArray(r.workPhotoUrls) ? r.workPhotoUrls : [],
            availability: r.availability === 'busy' ? 'busy' : 'available',
            status: ['pending', 'approved', 'rejected'].includes(r.status) ? r.status : 'approved',
            verified: r.verified === true,
            createdAt: serverTimestamp(),
            updatedAt: serverTimestamp(),
          });
        }
        await batch.commit();
      }
      await log('import_workers', 'workers', `imported ${rows.length}`);
      setMessage(`Imported ${rows.length} workers.`);
      await loadAll();
    } catch (e) { setMessage(String(e)); }
    finally { setLoading(false); }
  };

  const addAdmin = async (uid: string, email: string, name: string) => {
    const db = getDb();
    if (!db) return;
    try {
      await setDoc(doc(db, 'admins', uid), {
        email, name, active: true, createdAt: serverTimestamp(),
      });
      await log('add_admin', uid, email);
      setMessage('Admin added.');
      await loadAll();
    } catch (e) { setMessage(String(e)); }
  };

  const tabs: { id: Tab; label: string }[] = [
    { id: 'dashboard', label: 'Dashboard' },
    { id: 'workers', label: 'Workers' },
    { id: 'customers', label: 'Customers' },
    { id: 'categories', label: 'Categories' },
    { id: 'districts', label: 'Districts' },
    { id: 'localities', label: 'Localities' },
    { id: 'jobs', label: 'Jobs' },
    { id: 'enquiries', label: 'Enquiries' },
    { id: 'complaints', label: 'Complaints' },
    { id: 'reviews', label: 'Reviews' },
    { id: 'admins', label: 'Admins' },
    { id: 'logs', label: 'Audit log' },
    { id: 'reports', label: 'Reports' },
    { id: 'import', label: 'Import workers' },
  ];

  return (
    <div>
      <div className="tabs">
        {tabs.map((t) => (
          <button key={t.id} className={tab === t.id ? 'tab active' : 'tab'} onClick={() => setTab(t.id)}>{t.label}</button>
        ))}
        <button className="tab" onClick={loadAll} disabled={loading}>{loading ? 'Loading...' : 'Refresh'}</button>
      </div>

      {tab === 'dashboard' && (
        <div className="card">
          <h2>Counts</h2>
          <p>Workers: {workers.length} (pending {workers.filter((w) => w.status === 'pending').length}, approved {workers.filter((w) => w.status === 'approved').length})</p>
          <p>Customers: {customers.length}</p>
          <p>Users: {users.length}</p>
          <p>Jobs: {jobs.length} (open {jobs.filter((j) => j.status === 'open').length})</p>
          <p>Enquiries: {enquiries.length}</p>
          <p>Complaints: {complaints.length} (open {complaints.filter((c) => c.status === 'open').length})</p>
          <p>Reviews: {reviews.length}</p>
          <hr />
          <button onClick={loadStarterData}>Load starter data (categories/districts/localities)</button>
        </div>
      )}

      {tab === 'workers' && (
        <div className="card">
          <table>
            <thead><tr><th>Name</th><th>Profession</th><th>District</th><th>Status</th><th>Verified</th><th>Blocked user?</th><th>Actions</th></tr></thead>
            <tbody>
              {workers.map((w) => (
                <tr key={w.id}>
                  <td>{w.fullName}</td>
                  <td>{w.professionId}</td>
                  <td>{w.districtId}</td>
                  <td>{w.status}</td>
                  <td>{String(w.verified)}</td>
                  <td>{userBlocked(w.userId) ? 'Yes' : 'No'}</td>
                  <td className="row">
                    <button onClick={() => setWorkerStatus(w.id, 'approved')}>Approve</button>
                    <button onClick={() => setWorkerStatus(w.id, 'rejected')}>Reject</button>
                    <button onClick={() => setWorkerVerified(w.id, !w.verified)}>{w.verified ? 'Unverify' : 'Verify'}</button>
                    <button onClick={() => toggleBlockUser(w.userId, !userBlocked(w.userId))}>{userBlocked(w.userId) ? 'Unblock' : 'Block'}</button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}

      {tab === 'customers' && (
        <div className="card">
          <table>
            <thead><tr><th>Name</th><th>Email</th><th>Phone</th><th>Blocked?</th><th>Actions</th></tr></thead>
            <tbody>
              {customers.map((c) => (
                <tr key={c.id}>
                  <td>{c.name}</td>
                  <td>{users.find((u) => u.id === c.id)?.email}</td>
                  <td>{c.phone}</td>
                  <td>{userBlocked(c.id) ? 'Yes' : 'No'}</td>
                  <td><button onClick={() => toggleBlockUser(c.id, !userBlocked(c.id))}>{userBlocked(c.id) ? 'Unblock' : 'Block'}</button></td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}

      {tab === 'categories' && (
        <CategoriesTab categories={categories} onSave={saveCategory} onDelete={deleteCategory} />
      )}

      {tab === 'districts' && (
        <DistrictsTab districts={districts} onSave={saveDistrict} onDelete={deleteDistrict} />
      )}

      {tab === 'localities' && (
        <LocalitiesTab localities={localities} districts={districts} onSave={saveLocality} onDelete={deleteLocality} />
      )}

      {tab === 'jobs' && (
        <div className="card">
          <table>
            <thead><tr><th>ID</th><th>Category</th><th>District</th><th>Area</th><th>Status</th><th>Customer</th><th>Chosen worker</th></tr></thead>
            <tbody>
              {jobs.map((j) => (
                <tr key={j.id}>
                  <td className="small">{j.id}</td>
                  <td>{j.categoryId}</td>
                  <td>{j.districtId}</td>
                  <td>{j.areaName}</td>
                  <td>{j.status}</td>
                  <td className="small">{j.customerId}</td>
                  <td className="small">{j.chosenWorkerId}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}

      {tab === 'enquiries' && (
        <div className="card">
          <table>
            <thead><tr><th>ID</th><th>Customer</th><th>Worker</th><th>Status</th><th>Message</th></tr></thead>
            <tbody>
              {enquiries.map((e) => (
                <tr key={e.id}>
                  <td className="small">{e.id}</td>
                  <td className="small">{e.customerId}</td>
                  <td className="small">{e.workerId}</td>
                  <td>{e.status}</td>
                  <td>{e.message}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}

      {tab === 'complaints' && (
        <div className="card">
          <table>
            <thead><tr><th>ID</th><th>Reporter</th><th>Against</th><th>Reason</th><th>Status</th><th>Actions</th></tr></thead>
            <tbody>
              {complaints.map((c) => (
                <tr key={c.id}>
                  <td className="small">{c.id}</td>
                  <td className="small">{c.reporterId}</td>
                  <td className="small">{c.againstUserId}</td>
                  <td>{c.reason}</td>
                  <td>{c.status}</td>
                  <td className="row">
                    <button onClick={() => setComplaintStatus(c.id, 'resolved')}>Resolve</button>
                    <button onClick={() => setComplaintStatus(c.id, 'dismissed')}>Dismiss</button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}

      {tab === 'reviews' && (
        <div className="card">
          <table>
            <thead><tr><th>Job</th><th>Worker</th><th>Rating</th><th>Text</th><th>Actions</th></tr></thead>
            <tbody>
              {reviews.map((r) => (
                <tr key={r.id}>
                  <td className="small">{r.jobRequestId}</td>
                  <td className="small">{r.workerId}</td>
                  <td>{r.rating}</td>
                  <td>{r.text}</td>
                  <td><button onClick={() => deleteReview(r.id)}>Delete</button></td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}

      {tab === 'admins' && (
        <AdminsTab admins={admins} onAdd={addAdmin} />
      )}

      {tab === 'logs' && (
        <div className="card">
          <table>
            <thead><tr><th>Time</th><th>Admin</th><th>Action</th><th>Target</th><th>Details</th></tr></thead>
            <tbody>
              {logs.map((l) => (
                <tr key={l.id}>
                  <td className="small">{String(l.createdAt?.toDate?.() ?? l.createdAt)}</td>
                  <td className="small">{l.adminId}</td>
                  <td>{l.action}</td>
                  <td className="small">{l.targetId}</td>
                  <td className="small">{l.details}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}

      {tab === 'import' && (
        <div className="card">
          <h2>Import workers (JSON)</h2>
          <p>Paste a JSON array of worker objects, or choose a file. Required fields: fullName, professionId, districtId, localityId. Optional: id, publicLat/publicLng, experienceYears, description, skills, workingRadiusKm, availability, status, verified, photoUrl.</p>
          <input type="file" accept="application/json" onChange={(e) => {
            const f = e.target.files?.[0];
            if (!f) return;
            const reader = new FileReader();
            reader.onload = () => setImportJson(String(reader.result ?? ''));
            reader.readAsText(f);
          }} />
          <textarea style={{ width: '100%', minHeight: 240, marginTop: 12 }} value={importJson} onChange={(e) => setImportJson(e.target.value)} placeholder='[ { "fullName": "...", "professionId": "plumber", "districtId": "kollam", "localityId": "kollam-kundara", "publicLat": 8.9, "publicLng": 76.6 } ]' />
          <div className="row" style={{ marginTop: 12 }}>
            <button onClick={importWorkers} disabled={loading || !importJson.trim()}>{loading ? 'Importing...' : 'Import workers'}</button>
          </div>
        </div>
      )}

      {tab === 'reports' && (
        <div className="card">
          <h2>Reports</h2>
          <p>Workers by status:</p>
          <ul>
            {['pending', 'approved', 'rejected'].map((s) => (
              <li key={s}>{s}: {workers.filter((w) => w.status === s).length}</li>
            ))}
          </ul>
          <p>Jobs by status:</p>
          <ul>
            {['open', 'assigned', 'completed', 'cancelled'].map((s) => (
              <li key={s}>{s}: {jobs.filter((j) => j.status === s).length}</li>
            ))}
          </ul>
          <p>Complaints by status:</p>
          <ul>
            {['open', 'resolved', 'dismissed'].map((s) => (
              <li key={s}>{s}: {complaints.filter((c) => c.status === s).length}</li>
            ))}
          </ul>
          <p>Workers by district:</p>
          <ul>
            {districts.map((d) => (
              <li key={d.id}>{d.nameEnglish || d.id}: {workers.filter((w) => w.districtId === d.id).length}</li>
            ))}
          </ul>
        </div>
      )}
    </div>
  );
}

function CategoriesTab({ categories, onSave, onDelete }: any) {
  const [form, setForm] = useState({ id: '', nameEnglish: '', nameMalayalam: '', icon: '', order: 0, active: true, isNew: true });
  const [editing, setEditing] = useState<string | null>(null);

  const startEdit = (c: any) => {
    setEditing(c.id);
    setForm({ id: c.id, nameEnglish: c.nameEnglish || '', nameMalayalam: c.nameMalayalam || '', icon: c.icon || '', order: c.order || 0, active: c.active !== false, isNew: false });
  };
  const reset = () => {
    setEditing(null);
    setForm({ id: '', nameEnglish: '', nameMalayalam: '', icon: '', order: 0, active: true, isNew: true });
  };
  const submit = async () => {
    if (!form.id) return;
    await onSave(form.id, form, form.isNew);
    reset();
  };

  return (
    <div className="card">
      <h3>{editing ? 'Edit category' : 'Add category'}</h3>
      <div className="row">
        <input placeholder="id (slug)" value={form.id} onChange={(e) => setForm({ ...form, id: e.target.value })} disabled={!form.isNew} />
        <input placeholder="Name (English)" value={form.nameEnglish} onChange={(e) => setForm({ ...form, nameEnglish: e.target.value })} />
        <input placeholder="Name (Malayalam)" value={form.nameMalayalam} onChange={(e) => setForm({ ...form, nameMalayalam: e.target.value })} />
        <input placeholder="Icon" value={form.icon} onChange={(e) => setForm({ ...form, icon: e.target.value })} />
        <input placeholder="Order" type="number" value={form.order} onChange={(e) => setForm({ ...form, order: Number(e.target.value) })} />
        <label><input type="checkbox" checked={form.active} onChange={(e) => setForm({ ...form, active: e.target.checked })} /> Active</label>
        <button onClick={submit}>{editing ? 'Save' : 'Add'}</button>
        {editing && <button onClick={reset}>Cancel</button>}
      </div>
      <table style={{ marginTop: 12 }}>
        <thead><tr><th>ID</th><th>EN</th><th>ML</th><th>Order</th><th>Active</th><th>Actions</th></tr></thead>
        <tbody>
          {categories.map((c: any) => (
            <tr key={c.id}>
              <td>{c.id}</td>
              <td>{c.nameEnglish}</td>
              <td>{c.nameMalayalam}</td>
              <td>{c.order}</td>
              <td>{String(c.active)}</td>
              <td className="row">
                <button onClick={() => startEdit(c)}>Edit</button>
                <button onClick={() => onDelete(c.id)}>Delete</button>
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}

function DistrictsTab({ districts, onSave, onDelete }: any) {
  const [form, setForm] = useState({ id: '', nameEnglish: '', nameMalayalam: '', lat: 0, lng: 0, isNew: true });
  const [editing, setEditing] = useState<string | null>(null);
  const startEdit = (d: any) => {
    setEditing(d.id);
    const gp = d.geoPoint;
    const lat = gp?.latitude ?? gp?._lat ?? 0;
    const lng = gp?.longitude ?? gp?._long ?? 0;
    setForm({ id: d.id, nameEnglish: d.nameEnglish || '', nameMalayalam: d.nameMalayalam || '', lat, lng, isNew: false });
  };
  const reset = () => { setEditing(null); setForm({ id: '', nameEnglish: '', nameMalayalam: '', lat: 0, lng: 0, isNew: true }); };
  const submit = async () => { if (!form.id) return; await onSave(form.id, form, form.isNew); reset(); };
  return (
    <div className="card">
      <h3>{editing ? 'Edit district' : 'Add district'}</h3>
      <div className="row">
        <input placeholder="id (slug)" value={form.id} onChange={(e) => setForm({ ...form, id: e.target.value })} disabled={!form.isNew} />
        <input placeholder="Name (English)" value={form.nameEnglish} onChange={(e) => setForm({ ...form, nameEnglish: e.target.value })} />
        <input placeholder="Name (Malayalam)" value={form.nameMalayalam} onChange={(e) => setForm({ ...form, nameMalayalam: e.target.value })} />
        <input placeholder="Lat" type="number" value={form.lat} onChange={(e) => setForm({ ...form, lat: Number(e.target.value) })} />
        <input placeholder="Lng" type="number" value={form.lng} onChange={(e) => setForm({ ...form, lng: Number(e.target.value) })} />
        <button onClick={submit}>{editing ? 'Save' : 'Add'}</button>
        {editing && <button onClick={reset}>Cancel</button>}
      </div>
      <table style={{ marginTop: 12 }}>
        <thead><tr><th>ID</th><th>EN</th><th>ML</th><th>Lat</th><th>Lng</th><th>Actions</th></tr></thead>
        <tbody>
          {districts.map((d: any) => {
            const gp = d.geoPoint;
            const lat = gp?.latitude ?? gp?._lat ?? 0;
            const lng = gp?.longitude ?? gp?._long ?? 0;
            return (
              <tr key={d.id}>
                <td>{d.id}</td><td>{d.nameEnglish}</td><td>{d.nameMalayalam}</td><td>{lat}</td><td>{lng}</td>
                <td className="row">
                  <button onClick={() => startEdit(d)}>Edit</button>
                  <button onClick={() => onDelete(d.id)}>Delete</button>
                </td>
              </tr>
            );
          })}
        </tbody>
      </table>
    </div>
  );
}

function LocalitiesTab({ localities, districts, onSave, onDelete }: any) {
  const [form, setForm] = useState({ id: '', districtId: '', nameEnglish: '', nameMalayalam: '', lat: 0, lng: 0, isNew: true });
  const [editing, setEditing] = useState<string | null>(null);
  const startEdit = (l: any) => {
    setEditing(l.id);
    const gp = l.geoPoint;
    const lat = gp?.latitude ?? gp?._lat ?? 0;
    const lng = gp?.longitude ?? gp?._long ?? 0;
    setForm({ id: l.id, districtId: l.districtId || '', nameEnglish: l.nameEnglish || '', nameMalayalam: l.nameMalayalam || '', lat, lng, isNew: false });
  };
  const reset = () => { setEditing(null); setForm({ id: '', districtId: '', nameEnglish: '', nameMalayalam: '', lat: 0, lng: 0, isNew: true }); };
  const submit = async () => { if (!form.id) return; await onSave(form.id, form, form.isNew); reset(); };
  return (
    <div className="card">
      <h3>{editing ? 'Edit locality' : 'Add locality'}</h3>
      <div className="row">
        <input placeholder="id (slug)" value={form.id} onChange={(e) => setForm({ ...form, id: e.target.value })} disabled={!form.isNew} />
        <select value={form.districtId} onChange={(e) => setForm({ ...form, districtId: e.target.value })}>
          <option value="">District</option>
          {districts.map((d: any) => <option key={d.id} value={d.id}>{d.nameEnglish || d.id}</option>)}
        </select>
        <input placeholder="Name (English)" value={form.nameEnglish} onChange={(e) => setForm({ ...form, nameEnglish: e.target.value })} />
        <input placeholder="Name (Malayalam)" value={form.nameMalayalam} onChange={(e) => setForm({ ...form, nameMalayalam: e.target.value })} />
        <input placeholder="Lat" type="number" value={form.lat} onChange={(e) => setForm({ ...form, lat: Number(e.target.value) })} />
        <input placeholder="Lng" type="number" value={form.lng} onChange={(e) => setForm({ ...form, lng: Number(e.target.value) })} />
        <button onClick={submit}>{editing ? 'Save' : 'Add'}</button>
        {editing && <button onClick={reset}>Cancel</button>}
      </div>
      <table style={{ marginTop: 12 }}>
        <thead><tr><th>ID</th><th>District</th><th>EN</th><th>ML</th><th>Lat</th><th>Lng</th><th>Actions</th></tr></thead>
        <tbody>
          {localities.map((l: any) => {
            const gp = l.geoPoint;
            const lat = gp?.latitude ?? gp?._lat ?? 0;
            const lng = gp?.longitude ?? gp?._long ?? 0;
            return (
              <tr key={l.id}>
                <td>{l.id}</td><td>{l.districtId}</td><td>{l.nameEnglish}</td><td>{l.nameMalayalam}</td><td>{lat}</td><td>{lng}</td>
                <td className="row">
                  <button onClick={() => startEdit(l)}>Edit</button>
                  <button onClick={() => onDelete(l.id)}>Delete</button>
                </td>
              </tr>
            );
          })}
        </tbody>
      </table>
    </div>
  );
}

function AdminsTab({ admins, onAdd }: any) {
  const [uid, setUid] = useState('');
  const [email, setEmail] = useState('');
  const [name, setName] = useState('');
  return (
    <div className="card">
      <h3>Add admin</h3>
      <div className="row">
        <input placeholder="UID" value={uid} onChange={(e) => setUid(e.target.value)} />
        <input placeholder="Email" value={email} onChange={(e) => setEmail(e.target.value)} />
        <input placeholder="Name" value={name} onChange={(e) => setName(e.target.value)} />
        <button onClick={() => { onAdd(uid, email, name); setUid(''); setEmail(''); setName(''); }}>Add</button>
      </div>
      <table style={{ marginTop: 12 }}>
        <thead><tr><th>UID</th><th>Email</th><th>Name</th><th>Active</th></tr></thead>
        <tbody>
          {admins.map((a: any) => (
            <tr key={a.id}>
              <td className="small">{a.id}</td>
              <td>{a.email}</td>
              <td>{a.name}</td>
              <td>{String(a.active)}</td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}