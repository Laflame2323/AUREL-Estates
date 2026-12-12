"use client";
import {FormEvent,useEffect,useState} from "react";
import {createSupabaseBrowserClient} from "@/lib/supabase/client";
type Tenant={id:string;full_name:string;phone:string;email:string|null;unit_label:string|null;status:string;assigned_to:string|null;property_id:string|null;created_at:string};
type Property={id:string;title:string;address:string|null;city:string|null};
type Staff={user_id:string;full_name:string};
export default function RealEstateWorkspace(){
 const [rows,setRows]=useState<Tenant[]>([]),[properties,setProperties]=useState<Property[]>([]),[staff,setStaff]=useState<Staff[]>([]);
 const [role,setRole]=useState(""),[realEstateDivisionId,setRealEstateDivisionId]=useState(""),[busy,setBusy]=useState(true),[saving,setSaving]=useState(false),[error,setError]=useState(""),[notice,setNotice]=useState(""),[search,setSearch]=useState("");
 const [form,setForm]=useState({full_name:"",phone:"",email:"",property_id:"",unit_label:"",assigned_to:""});
 const db=createSupabaseBrowserClient();
 async function load(){
  setBusy(true);setError("");
  const {data:{user}}=await db.auth.getUser();
  if(!user){window.location.href="/company-login";return;}
  const {data:p,error:pe}=await db.from("user_profiles").select("role,division_id,active").eq("user_id",user.id).maybeSingle();
  if(pe||!p||!p.active){setError("Your company profile is not active. Contact central administration.");setBusy(false);return;}
  setRole(p.role);
  const {data:division}=await db.from("company_divisions").select("id").eq("code","real_estate").maybeSingle();
  if(division?.id)setRealEstateDivisionId(division.id);
  const [tr,pr,sr]=await Promise.all([
   db.from("tenants").select("id,full_name,phone,email,unit_label,status,assigned_to,property_id,created_at").eq("division_id",p.division_id||"00000000-0000-0000-0000-000000000000").order("created_at",{ascending:false}),
   db.from("properties").select("id,title,address,city").order("title"),
   db.from("user_profiles").select("user_id,full_name").eq("division_id",p.division_id||"00000000-0000-0000-0000-000000000000").eq("role","employee").eq("active",true)
  ]);
  if(tr.error)setError(tr.error.message);else setRows((tr.data||[]) as Tenant[]);
  if(pr.error)setError(pr.error.message);else setProperties((pr.data||[]) as Property[]);
  if(sr.error)setError(sr.error.message);else setStaff((sr.data||[]) as Staff[]);
  setBusy(false);
 }
 useEffect(()=>{load();},[]);
 async function addTenant(e:FormEvent<HTMLFormElement>){
  e.preventDefault();setSaving(true);setError("");setNotice("");
  const {data:{user}}=await db.auth.getUser();
  const {data:p}=await db.from("user_profiles").select("division_id,role").eq("user_id",user?.id||"").maybeSingle();
  if(!p||p.role!=="super_admin"||!realEstateDivisionId){setError("Only central administration can create and assign tenant records. Confirm the Real Estate division is configured.");setSaving(false);return;}
  const {error:e2}=await db.from("tenants").insert({division_id:p.division_id||realEstateDivisionId,full_name:form.full_name.trim(),phone:form.phone.trim(),email:form.email.trim()||null,property_id:form.property_id||null,unit_label:form.unit_label.trim()||null,assigned_to:form.assigned_to||null,created_by:user?.id,status:"active"});
  if(e2)setError(e2.message);else{setNotice("Tenant record created and assigned.");setForm({full_name:"",phone:"",email:"",property_id:"",unit_label:"",assigned_to:""});await load();}
  setSaving(false);
 }
 async function assignTenant(id:string,assigned_to:string|null){
  if(role!=="super_admin"){setError("Only central administration can reassign tenants.");return;}
  const {error:e}=await db.from("tenants").update({assigned_to}).eq("id",id);
  if(e)setError(e.message);else{setNotice("Tenant assignment updated.");await load();}
 }
 const filtered=rows.filter(r=>[r.full_name,r.phone,r.unit_label||""].join(" ").toLowerCase().includes(search.toLowerCase()));
 if(busy)return <main className="company-shell"><div className="company-loading">Loading Real Estate records…</div></main>;
 return <main className="company-shell"><aside className="company-sidebar"><a className="brand" href="/company"><span className="brand-mark">G</span><span>GLOBAL TRUST<small>REAL ESTATE</small></span></a><p className="company-kicker">REAL ESTATE</p><a href="/company">Overview</a><a className="company-active" href="/company/real-estate">Tenant records</a><a href="/company/complaints">Complaints</a><a href="/company/payments">Rent verification</a><a className="company-signout" href="/company">Back to workspace</a></aside><section className="company-main"><header className="company-top"><span>REAL ESTATE / TENANT MANAGEMENT</span><span>{role.replace("_"," ").toUpperCase()}</span></header><div className="company-welcome"><p className="eyebrow">PROPERTY OPERATIONS</p><h1>Tenant <em>records.</em></h1><p>Employees see only tenants assigned to them. Assignment and transfer are controlled by central administration.</p></div>{error&&<p className="auth-message" role="alert">{error}</p>}{notice&&<p className="notice">{notice}</p>}{role==="super_admin"&&<section className="company-panel"><p className="eyebrow">CENTRAL ADMINISTRATION</p><h2>Register a tenant</h2><form className="gt-form" onSubmit={addTenant}><label>Tenant full name<input required minLength={2} maxLength={120} value={form.full_name} onChange={e=>setForm({...form,full_name:e.target.value})}/></label><label>Phone number<input required minLength={7} maxLength={24} value={form.phone} onChange={e=>setForm({...form,phone:e.target.value})}/></label><label>Email address<input type="email" value={form.email} onChange={e=>setForm({...form,email:e.target.value})}/></label><label>Property<select value={form.property_id} onChange={e=>setForm({...form,property_id:e.target.value})}><option value="">Select property</option>{properties.map(p=><option key={p.id} value={p.id}>{p.title} — {[p.address,p.city].filter(Boolean).join(", ")}</option>)}</select></label><label>Unit / apartment<input value={form.unit_label} onChange={e=>setForm({...form,unit_label:e.target.value})}/></label><label>Assign employee<select value={form.assigned_to} onChange={e=>setForm({...form,assigned_to:e.target.value})}><option value="">Unassigned</option>{staff.map(s=><option key={s.user_id} value={s.user_id}>{s.full_name}</option>)}</select></label><div className="wide gt-form-actions"><button className="button button-dark" disabled={saving}>{saving?"Saving…":"Create tenant record"}</button></div></form></section>}<section className="company-panel"><div className="panel-heading"><div><p className="eyebrow">SECURE TENANT REGISTER</p><h2>Tenant directory</h2></div><input className="gt-search" placeholder="Search visible tenants…" value={search} onChange={e=>setSearch(e.target.value)}/></div>{filtered.length===0?<p>No tenant records are currently visible in your assigned scope.</p>:<div className="gt-table-wrap"><table className="gt-table"><thead><tr><th>Tenant</th><th>Phone</th><th>Property / unit</th><th>Status</th>{role==="super_admin"&&<th>Assignment</th>}</tr></thead><tbody>{filtered.map(t=><tr key={t.id}><td><b>{t.full_name}</b><small>{t.email||"No email supplied"}</small></td><td>{t.phone}</td><td>{properties.find(p=>p.id===t.property_id)?.title||"Not linked"}<small>{t.unit_label||"Unit not specified"}</small></td><td>{t.status}</td>{role==="super_admin"&&<td><select value={t.assigned_to||""} onChange={e=>assignTenant(t.id,e.target.value||null)}><option value="">Unassigned</option>{staff.map(s=><option key={s.user_id} value={s.user_id}>{s.full_name}</option>)}</select></td>}</tr>)}</tbody></table></div>}</section><footer className="company-footer">TENANT DATA IS RESTRICTED BY ASSIGNMENT AND DIVISION</footer></section></main>;
}
