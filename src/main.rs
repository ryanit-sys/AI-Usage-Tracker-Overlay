#![windows_subsystem="windows"]
use serde_json::{json,Value};
use std::{env,fs,io::{Read,Seek,SeekFrom},path::{Path,PathBuf},process::Command,os::windows::process::CommandExt,time::SystemTime};

fn collect(p:&Path,out:&mut Vec<(SystemTime,PathBuf)>){
 for e in fs::read_dir(p).into_iter().flatten().flatten(){
  let Ok(t)=e.file_type() else {continue};
  if t.is_dir(){collect(&e.path(),out)}
  else if t.is_file() && e.path().extension().is_some_and(|x|x=="jsonl"){
   if let Ok(m)=e.metadata().and_then(|m|m.modified()){out.push((m,e.path()))}
  }
 }
}
fn codex(home:&Path)->Value{
 let mut files=vec![];
 collect(&env::var_os("CODEX_HOME").map(PathBuf::from).unwrap_or(home.join(".codex")).join("sessions"),&mut files);
 files.sort_unstable();
 let mut best=Value::Null;
 for (_,path) in files.iter().rev().take(12){
  let Ok(mut f)=fs::File::open(path) else {continue};
  let size=f.metadata().map(|x|x.len()).unwrap_or(0);
  let mut buf=vec![];
  if f.seek(SeekFrom::Start(size.saturating_sub(2097152))).is_err() || f.read_to_end(&mut buf).is_err(){continue}
  for line in String::from_utf8_lossy(&buf).lines().rev(){
   if !line.contains("rate_limits"){continue}
   let Ok(v)=serde_json::from_str::<Value>(line) else {continue};
   let r=&v["payload"]["rate_limits"];
   if v["payload"]["type"]!="token_count" || (!r["limit_id"].is_null() && r["limit_id"]!="codex") || !r["primary"]["used_percent"].is_number(){continue}
   if v["timestamp"].as_str()>best["time"].as_str(){
    best=json!({"time":v["timestamp"],"rows":[&r["primary"],&r["secondary"]]});
   }
   break
  }
 }
 best
}
fn main(){
 let home=PathBuf::from(env::var_os("USERPROFILE").unwrap());
 let cache=home.join(".quotaview-claude.json");
 match env::args().nth(1).as_deref(){
 Some("--claude")=>{
  let Ok(v)=serde_json::from_reader::<_,Value>(std::io::stdin()) else{return};
  let row=|key:&str,n:u32|{
   let r=&v["rate_limits"][key];
   json!({"window_minutes":n,"used_percent":r["used_percentage"].as_f64(),"resets_at":r["resets_at"].as_i64()})
  };
  let rows=[row("five_hour",300),row("seven_day",10080)];
  let mut labels=vec![];
  for (r,k) in rows.iter().zip(["5h","7d"]){
   if let Some(p)=r["used_percent"].as_f64(){labels.push(format!("{k} {p}%"))}
  }
  if !labels.is_empty(){
   let now=SystemTime::now().duration_since(SystemTime::UNIX_EPOCH).unwrap().as_secs();
   let _=fs::write(cache,json!({"time":now,"rows":rows}).to_string());
   println!("Claude | {}",labels.join(" | "));
  }else{println!("Claude | N/A")}
 }
 Some("--read")=>{
  let c:Value=fs::read(cache).ok().and_then(|b|serde_json::from_slice(&b).ok()).unwrap_or_default();
  println!("{}",json!({"Codex":codex(&home),"Claude":c}));
 }
 _=>{
  let _=Command::new("powershell.exe").creation_flags(0x08000000)
   .env("QUOTA_EXE",env::current_exe().unwrap())
   .args(["-NoProfile","-STA","-Command",include_str!("ui.ps1")]).status();
 }
 }
}
