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
fn antigravity(v:&Value,now:u64)->Value{
 let mut result=json!({});
 for (id,name) in [("gemini","AG Gemini"),("3p","AG C/GPT")]{
  let mut rows=vec![];
  for (suffix,minutes) in [("5h",300),("weekly",10080)]{
   let q=&v["quota"][format!("{id}-{suffix}")];
   if q["disabled"]==true {continue}
   let Some(left)=q["remaining_fraction"].as_f64().filter(|p|(0.0..=1.0).contains(p)) else{continue};
   let reset=q["reset_in_seconds"].as_f64().filter(|s|*s>0.0 && *s<31536000.0).map(|s|now+s.ceil() as u64)
     .or_else(||q["reset_time"].as_str().and_then(utc_seconds));
   let Some(end)=reset.filter(|t|*t>now) else{continue};
   rows.push(json!({"window_minutes":minutes,"used_percent":((1.0-left)*1000.0).round()/10.0,"resets_at":end}));
  }
  if !rows.is_empty(){result[name]=json!({"time":now,"rows":rows});}
 }
 result
}
fn utc_seconds(s:&str)->Option<u64>{
 let s=s.strip_suffix('Z')?.split('.').next()?;
 let parts:Vec<u64>=s.split(['-','T',':']).map(str::parse).collect::<Result<_,_>>().ok()?;
 let [y,m,d,h,min,sec]=parts[..] else{return None};
 if !(1970..=2200).contains(&y)||!(1..=12).contains(&m)||h>23||min>59||sec>59{return None}
 let leap=|n:u64|u64::from(n%4==0 && (n%100!=0||n%400==0));
 let months=[31,28+leap(y),31,30,31,30,31,31,30,31,30,31];
 let i=m as usize-1;
 if d==0||d>months[i]{return None}
 let days=(1970..y).map(|n|365+leap(n)).sum::<u64>()+months[..i].iter().sum::<u64>()+d-1;
 Some(days*86400+h*3600+min*60+sec)
}
#[test]
fn quota_groups(){
 assert_eq!(utc_seconds("2024-02-29T00:00:00Z"),Some(1709164800));
 let v=json!({"quota":{"gemini-weekly":{"remaining_fraction":0.9378,"reset_in_seconds":70},"3p-5h":{"remaining_fraction":0,"reset_in_seconds":10},"gemini-5h":{"disabled":true,"remaining_fraction":0.5,"reset_in_seconds":8}}});
 let a=antigravity(&v,10);
 assert_eq!(a["AG Gemini"]["rows"][0]["used_percent"],6.2);
 assert_eq!(a["AG C/GPT"]["rows"][0]["used_percent"],100.0);
 assert_eq!(antigravity(&json!({}),10),json!({}));
}
fn main(){
 let home=PathBuf::from(env::var_os("USERPROFILE").unwrap());
 let cache=home.join(".quotaview-claude.json");
 let ag=home.join(".ai-overlay-antigravity.json");
 match env::args().nth(1).as_deref(){
 Some("--sync-ag")=>{
  let Ok(exe)=env::current_exe() else{return};
  let cli=exe.with_file_name("agy.exe");
  if !cli.is_file(){return}
  let Ok(out)=Command::new(cli).args(["usage","--json"]).creation_flags(0x08000000).output() else{return};
  if !out.status.success(){return}
  let Ok(v)=serde_json::from_slice::<Value>(&out.stdout) else{return};
  let Some(groups)=v["command"]["data"]["groups"].as_array() else{return};
  let mut input=json!({"quota":{}});
  for g in groups{
   for b in g["buckets"].as_array().into_iter().flatten(){
    if let Some(id)=b["id"].as_str(){input["quota"][id]=b.clone()}
   }
  }
  let now=SystemTime::now().duration_since(SystemTime::UNIX_EPOCH).unwrap().as_secs();
  let _=fs::write(ag,antigravity(&input,now).to_string());
 }
 Some("--antigravity")=>{
  let Ok(v)=serde_json::from_reader::<_,Value>(std::io::stdin()) else{return};
  if !v["quota"].is_object(){return}
  let now=SystemTime::now().duration_since(SystemTime::UNIX_EPOCH).unwrap().as_secs();
  let data=antigravity(&v,now);
  if fs::write(ag,data.to_string()).is_err(){eprintln!("Could not save Antigravity quota");}
 }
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
 Some("--read") | Some("--other")=>{
  let c:Value=fs::read(cache).ok().and_then(|b|serde_json::from_slice(&b).ok()).unwrap_or_default();
  let a:Value=fs::read(ag).ok().and_then(|b|serde_json::from_slice(&b).ok()).unwrap_or_default();
  println!("{}",json!({"Codex":if env::args().nth(1).as_deref()==Some("--read"){codex(&home)}else{Value::Null},"Claude":c,"AG Gemini":a["AG Gemini"],"AG C/GPT":a["AG C/GPT"]}));
 }
 _=>{
  let exe=env::current_exe().unwrap();
  let _=Command::new(exe.with_file_name("OverlayUI.exe")).creation_flags(0x08000000).spawn();
 }
 }
}

