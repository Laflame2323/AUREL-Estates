"use client";
import {FormEvent,useState} from "react";
import {createSupabaseBrowserClient} from "@/lib/supabase/client";

export default function CompanyLogin(){
 const [email,setEmail]=useState("");
 const [password,setPassword]=useState("");
 const [busy,setBusy]=useState(false);
 const [message,setMessage]=useState("");
 async function submit(e:FormEvent<HTMLFormElement>){
  e.preventDefault();setBusy(true);setMessage("");
  try{
   const db=createSupabaseBrowserClient();
   const {data,error}=await db.auth.signInWithPassword({email:email.trim(),password});
   if(error)throw error;
   const {data:profile,error:profileError}=await db.from("user_profiles").select("role,division_id,active").eq("user_id",data.user.id).maybeSingle();
   if(profileError)throw profileError;
   if(profile?.active){window.location.href="/company";return;}
   if(data.user.app_metadata?.role==="manager"){window.location.href="/dashboard";return;}
   await db.auth.signOut();
   throw new Error("This account has not yet been assigned a company role. Please contact the system administrator.");
  }catch(err){setMessage(err instanceof Error?err.message:"Unable to sign in. Please try again.");}
  finally{setBusy(false);}
 }
 return <main className="manager-login-page"><div className="announcement">GLOBAL TRUST · COMPANY MANAGEMENT PLATFORM</div><nav className="nav shell"><a className="brand" href="/"><span className="brand-mark">G</span><span>GLOBAL TRUST<small>MANAGEMENT PORTAL</small></span></a><a className="nav-cta" href="/">Back to website ↗</a></nav><section className="manager-login-content"><section className="auth-card"><p className="eyebrow">AUTHORISED PERSONNEL ONLY</p><h1>Company <em>sign in.</em></h1><p className="auth-intro">Use your assigned company account. Your dashboard and records are limited to your role and division.</p><form onSubmit={submit}><label>Email address</label><input type="email" autoComplete="username" required value={email} onChange={e=>setEmail(e.target.value)}/><label>Password</label><input type="password" autoComplete="current-password" required value={password} onChange={e=>setPassword(e.target.value)}/><button className="button button-dark auth-submit" disabled={busy}>{busy?"Signing in…":"Continue securely ↗"}</button></form>{message&&<p className="auth-message" role="alert">{message}</p>}</section><p className="auth-foot">REAL ESTATE · WELLNESS HUB · CENTRAL ADMINISTRATION</p></section></main>;
}