"use client";
import {useEffect,useState} from "react";
import {createSupabaseBrowserClient} from "@/lib/supabase/client";
type Profile={user_id:string;full_name:string;role:string;division_id:string|null;active:boolean};
type Division={id:string;code:string;name:string};
export default function CompanyDashboard(){
 const [profile,setProfile]=useState<Profile|null>(null);
 const [division,setDivision]=useState<Division|null>(null);
 const [counts,setCounts]=useState({tenants:0,complaints:0,payments:0,wellness:0});
 const [message,setMessage]=useState("Loading your secure workspace…");
 const [busy,setBusy]=useState(true);
 useEffect(()=>{let live=true;(async()=>{
  const db=createSupabaseBrowserClient();
  const {data:{user},error}=await db.auth.getUser();
  if(error||!user){window.location.replace("/company-login");return;}
  const {data:p,error:pe}=await db.from("user_profiles").select("user_id,full_name,role,division_id,active").eq("user_id",user.id).maybeSingle();
  if(pe||!p||!p.active){await db.auth.signOut();window.location.replace("/company-login");return;}
  if(!live)return;setProfile(p as Profile);
  let d:Division|null=null;
  if(p.division_id){const {data}=await db.from("company_divisions").select("id,code,name").eq("id",p.division_id).maybeSingle();d=data as Division|null;}
  if(live)setDivision(d);
  const jobs=[];
  if(p.role==="super_admin"||d?.code==="real_estate"){
   jobs.push(db.from("tenants").select("id",{count:"exact",head:true}));
   jobs.push(db.from("tenant_complaints").select("id",{count:"exact",head:true}).neq("status","closed"));
   jobs.push(db.from("rent_payment_submissions").select("id",{count:"exact",head:true}).eq("status","pending_verification"));
  }
  if(p.role==="super_admin"||d?.code==="wellness")jobs.push(db.from("wellness_sales").select("id",{count:"exact",head:true}));
  const values=await Promise.all(jobs);
  if(!live)return;
  if(p.role==="super_admin"||d?.code==="real_estate")setCounts(v=>({...v,tenants:values[0]?.count||0,complaints:values[1]?.count||0,payments:values[2]?.count||0}));
  if(p.role==="super_admin"||d?.code==="wellness"){const idx=p.role==="super_admin"?3:0;setCounts(v=>({...v,wellness:values[idx]?.count||0}));}
  setMessage("Your access is active. Data shown is limited by your assigned permissions.");
  setBusy(false);
 })();return()=>{live=false}},[]);
 async function signOut(){const db=createSupabaseBrowserClient();await db.auth.signOut();window.location.href="/company-login";}
 if(busy)return <main className="company-shell"><div className="company-loading">{message}</div></main>;
 if(!profile)return null;
 const admin=profile.role==="super_admin";
 const realEstate=admin||division?.code==="real_estate";
 const wellness=admin||division?.code==="wellness";
 return <main className="company-shell"><aside className="company-sidebar"><a className="brand" href="/"><span className="brand-mark">G</span><span>GLOBAL TRUST<small>COMPANY PLATFORM</small></span></a><p className="company-kicker">WORKSPACE</p><a className="company-active" href="/company">Overview</a>{realEstate&&<><p className="company-kicker">REAL ESTATE</p><a href="/company/real-estate">Tenant & property management</a><a href="/company/agreements">Rental agreements</a><a href="/company/complaints">Complaints</a><a href="/company/payments">Rent verification</a></>}{wellness&&<><p className="company-kicker">WELLNESS HUB</p><a href="/company/wellness">Products & services</a><a href="/company/wellness/sales">Customers & sales</a></>}{admin&&<><p className="company-kicker">ADMINISTRATION</p><a href="/company/users">Staff & permissions</a></>}<button className="company-signout" onClick={signOut}>Sign out ↗</button></aside><section className="company-main"><header className="company-top"><span>GLOBAL TRUST / SECURE WORKSPACE</span><span>{profile.role.replace("_"," ").toUpperCase()}</span></header><div className="company-welcome"><p className="eyebrow">COMPANY MANAGEMENT PLATFORM</p><h1>Welcome, <em>{profile.full_name}</em></h1><p>{admin?"Central administration · All divisions":division?.name||"Assigned division"} · {message}</p></div><div className="company-stats">{realEstate&&<><article><span>REGISTERED TENANTS</span><strong>{counts.tenants}</strong><small>Records within your permitted access</small></article><article><span>OPEN COMPLAINTS</span><strong>{counts.complaints}</strong><small>Awaiting closure</small></article><article><span>PAYMENTS TO VERIFY</span><strong>{counts.payments}</strong><small>Manager approval required</small></article></>}{wellness&&<article><span>WELLNESS SALES</span><strong>{counts.wellness}</strong><small>Recorded sales in your division</small></article>}</div><section className="company-panel"><p className="eyebrow">YOUR WORKSPACES</p><h2>Choose a division</h2><div className="company-cards">{realEstate&&<a href="/company/real-estate"><span>01 / PROPERTY OPERATIONS</span><h3>Real Estate</h3><p>Tenant records, properties, rent history, payment evidence and maintenance complaints.</p><b>Open workspace ↗</b></a>}{wellness&&<a href="/company/wellness"><span>02 / WELLNESS OPERATIONS</span><h3>Lilong and Nuga Wellness Hub</h3><p>Catalogue, customers, sales and approved promotional activity.</p><b>Open workspace ↗</b></a>}{admin&&<a href="/company/users"><span>03 / CENTRAL CONTROL</span><h3>Staff and permissions</h3><p>Manage division access, employee accounts and management assignments.</p><b>Manage access ↗</b></a>}</div></section><footer className="company-footer">PRIVATE COMPANY SYSTEM · ACCESS IS MONITORED</footer></section></main>;
}