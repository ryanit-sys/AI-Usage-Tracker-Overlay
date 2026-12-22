using System;
using System.IO;
using System.Linq;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Windows.Forms;
using System.Collections.Generic;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Web.Script.Serialization;
using System.Threading.Tasks;

class Pref {
 public string monitor="follow";
 public string reset="countdown";
 public bool glow=true,auto=true,dodge=true,transparent=false;
 public string lang="en",mode="Remaining";
 public int strength=50,fontSize=11;
 public List<string> excluded=new List<string>(),positions=new List<string>{"Bottom right"};
}
class Row {public int window_minutes;public double? used_percent;public long? resets_at;}
class Provider {public object time;public Row[] rows;}
class Pane:Form {
 [DllImport("user32.dll")]public static extern bool RegisterHotKey(IntPtr h,int id,uint m,uint k);
 [DllImport("user32.dll")]static extern bool UpdateLayeredWindow(IntPtr h,IntPtr dest,ref Point pt,ref Size size,IntPtr dc,ref Point zero,uint key,ref uint blend,uint flags);
 [DllImport("gdi32.dll")]public static extern IntPtr CreateCompatibleDC(IntPtr dc);
 [DllImport("gdi32.dll")]public static extern bool DeleteDC(IntPtr dc);
 [DllImport("gdi32.dll")]public static extern IntPtr SelectObject(IntPtr dc,IntPtr obj);
 [DllImport("gdi32.dll")]public static extern bool DeleteObject(IntPtr obj);
 [DllImport("gdi32.dll")]public static extern IntPtr CreateDIBSection(IntPtr dc,int[] header,uint use,out IntPtr pixels,IntPtr section,uint offset);
 [StructLayout(LayoutKind.Sequential)] struct Data {public int attr;public IntPtr ptr;public int size;}
 [DllImport("user32.dll")] static extern int SetWindowCompositionAttribute(IntPtr h,ref Data data);
 public void Blur(int strength){
 var d=new Data{attr=19,ptr=Marshal.AllocHGlobal(16),size=16};
 try{Marshal.Copy(new int[]{strength==0?0:strength<=50?3:4,0,((strength*2)<<24)|0x20170F,0},0,d.ptr,4);SetWindowCompositionAttribute(Handle,ref d);}catch(EntryPointNotFoundException){}finally{Marshal.FreeHGlobal(d.ptr);}
 }
 public Pane(){FormBorderStyle=FormBorderStyle.None;ShowInTaskbar=false;TopMost=true;StartPosition=FormStartPosition.Manual;Text="AI Usage Tracker Overlay";}
 protected override bool ShowWithoutActivation{get{return true;}}
 const int WS_EX_NOACTIVATE=0x08000000, WS_EX_LAYERED=0x80000, WS_EX_TOOLWINDOW=0x80, WS_EX_TRANSPARENT=0x20;
 protected override CreateParams CreateParams{get{var p=base.CreateParams;
 p.ExStyle|=WS_EX_NOACTIVATE|WS_EX_LAYERED|WS_EX_TOOLWINDOW|WS_EX_TRANSPARENT;
 return p;}}
 protected override void WndProc(ref Message m){
 const int WM_NCHITTEST=0x84, HTTRANSPARENT=-1, WM_MOUSEACTIVATE=0x21, MA_NOACTIVATE=3;
 if(m.Msg==WM_NCHITTEST){m.Result=new IntPtr(HTTRANSPARENT);return;}
 if(m.Msg==WM_MOUSEACTIVATE){m.Result=new IntPtr(MA_NOACTIVATE);return;}
 if(m.Msg==786){HUD.Open();return;}
 base.WndProc(ref m);
 }
 [DllImport("gdi32.dll")] static extern IntPtr CreateRoundRectRgn(int left,int top,int right,int bottom,int ellipseWidth,int ellipseHeight);
 [DllImport("user32.dll")] static extern int SetWindowRgn(IntPtr hwnd,IntPtr region,bool redraw);
 Size clippedSize;
 [DllImport("dwmapi.dll")] static extern int DwmSetWindowAttribute(IntPtr hwnd,int attribute,ref int value,int size);
 protected override void OnHandleCreated(EventArgs e){
  base.OnHandleCreated(e);
  clippedSize=Size.Empty;
  const int DWMWA_BORDER_COLOR=34;
  int none=unchecked((int)0xFFFFFFFE);
  DwmSetWindowAttribute(Handle,DWMWA_BORDER_COLOR,ref none,sizeof(int));
 }
 public void PaintAt(Point pt,Size size,IntPtr dc,float scale){
 var zero=Point.Empty;uint blend=0x01FF0000;
 UpdateLayeredWindow(Handle,IntPtr.Zero,ref pt,ref size,dc,ref zero,0,ref blend,2);
 if(clippedSize!=size){
  // Clip the native blur and glow to the outer edge of the rounded card.
  int diameter=(int)Math.Round(HUD.CornerRadius*2*scale);
  int inset=Math.Max(1,(int)Math.Round(scale));
  var region=CreateRoundRectRgn(inset,inset,size.Width+1-inset,size.Height+1-inset,diameter,diameter);
  if(region!=IntPtr.Zero){
   if(SetWindowRgn(Handle,region,true)!=0)clippedSize=size;
   else DeleteObject(region);
  }
 }
 if(!Visible)Show();
 }
}
class HUD {
 public const int CornerRadius=14;
 static readonly string[] names={"Codex","Claude","AG Gemini","AG C/GPT"},titles={"Codex","Claude Code","Antigravity · Gemini","Antigravity · Claude / GPT"},corners={"Top left","Top right","Bottom left","Bottom right"},vn={"Trên bên trái","Trên bên phải","Dưới bên trái","Dưới bên phải"};
 static readonly string file=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"AIUsageTrackerOverlay.json"),exe=Path.Combine(Application.StartupPath,"AIUsageTrackerOverlay.exe");
 static JavaScriptSerializer json=new JavaScriptSerializer();
 static Pref p=new Pref();
 static string T(string en,string vi){return p.lang=="vi"?vi:en;}
 static Dictionary<string,Provider> data=new Dictionary<string,Provider>();
 static List<int> active=new List<int>();
 static Pane pane;
 static int selectedCorner=3;
 static void SelectCorner(int index){
  selectedCorner=index<0?3:index;
  p.positions=new List<string>{corners[selectedCorner]};
  dirty=true;
 }
 static NotifyIcon tray;
 static ContextMenuStrip menu;
 static bool hidden,busy;
 static int running;
 static long nextScan,nextRead,nextAg,preview,now;
 static Stopwatch clock=Stopwatch.StartNew();
 static System.Threading.EventWaitHandle signal;
 static string StartupLink(){
 return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Startup),"AI Usage Tracker Overlay.lnk");
 }
 static readonly string taskName="AI Usage Tracker Overlay - "+System.Security.Principal.WindowsIdentity.GetCurrent().User.Value;
 static readonly string paused=file+".paused";
 static dynamic Scheduler(){
  dynamic service=Activator.CreateInstance(Type.GetTypeFromProgID("Schedule.Service"));
  service.Connect();
  return service;
 }
 static bool Scheduled(){
  try{return Scheduler().GetFolder(@"\").GetTask(taskName).Enabled;}catch{return false;}
 }
 static void Schedule(){
  dynamic service=Scheduler(), def=service.NewTask(0);
  def.RegistrationInfo.Description="Check once per minute for supported AI apps while signed in.";
  def.Principal.UserId=System.Security.Principal.WindowsIdentity.GetCurrent().Name;
  def.Principal.LogonType=3; // interactive user, no stored password
  def.Settings.DisallowStartIfOnBatteries=false;
  def.Settings.StopIfGoingOnBatteries=false;
  def.Settings.ExecutionTimeLimit="PT0S";
  def.Settings.MultipleInstances=2;
  dynamic trigger=def.Triggers.Create(1);
  trigger.StartBoundary=DateTime.Now.AddMinutes(1).ToString("yyyy-MM-ddTHH:mm:ss",System.Globalization.CultureInfo.InvariantCulture);
  trigger.Repetition.Interval="PT1M";
  dynamic action=def.Actions.Create(0);
  action.Path=Application.ExecutablePath;
  action.WorkingDirectory=Application.StartupPath;
  action.Arguments="--check-ai";
  service.GetFolder(@"\").RegisterTaskDefinition(taskName,def,6,null,null,3);
 }
 static void ToggleStartup(){
  try{
   if(Scheduled())Scheduler().GetFolder(@"\").DeleteTask(taskName,0);
   else Schedule();
   File.Delete(StartupLink());
  }catch(Exception err){MessageBox.Show(err.Message,"AI Usage Tracker Overlay");}
 }
 static void MigrateStartup(){
  if(!File.Exists(StartupLink()))return;
  try{
   dynamic shell=Activator.CreateInstance(Type.GetTypeFromProgID("WScript.Shell"));
   string target=shell.CreateShortcut(StartupLink()).TargetPath;
   if(!String.Equals(target,Application.ExecutablePath,StringComparison.OrdinalIgnoreCase))return;
   Schedule();
   File.Delete(StartupLink());
  }catch(Exception err){MessageBox.Show(err.Message,"AI Usage Tracker Overlay");}
 }
 static void PauseUntilNextApp(){
  try{File.WriteAllText(paused,Scan().ToString());}catch(IOException){}catch(UnauthorizedAccessException){}
  Application.ExitThread();
 }
 static bool CanStart(bool automatic){
  try{
   if(automatic){
    int current=Scan(),previous=0;
    if(File.Exists(paused))int.TryParse(File.ReadAllText(paused),out previous);
    if(current==0){File.Delete(paused);return false;}
    if((current&~previous)==0){
     if(previous!=current)File.WriteAllText(paused,current.ToString());
     return false;
    }
   }
   File.Delete(paused);
  }catch(IOException){return !automatic;}catch(UnauthorizedAccessException){return !automatic;}
  return true;
 }
 static int Scan(){
 int mask=0;
 foreach(string name in new[]{"ChatGPT","Codex","Claude","Antigravity","agy"}){
 foreach(var proc in Process.GetProcessesByName(name))using(proc){
 try{
 bool w=proc.MainWindowHandle!=IntPtr.Zero;
 if(name=="Antigravity"){if(w)mask|=12;continue;}
 string path=proc.MainModule.FileName.ToLowerInvariant();
 if(name=="ChatGPT"&&w&&path.Contains("openai.codex"))mask|=1;
 if(name=="Codex"&&(w||!path.EndsWith(@"\resources\codex.exe")))mask|=1;
 if(name=="Claude"&&(w||(!path.Contains(@"\windowsapps\")&&!path.Contains(@"\anthropicclaude\")&&!path.Contains(@"\programs\claude\"))))mask|=2;
 if(name=="agy"&&path!=Path.Combine(Application.StartupPath,"agy.exe").ToLowerInvariant())mask|=12;
 }catch{}
 }}
 return mask;
 }
 static string Run(string arg){
 using(var child=Process.Start(new ProcessStartInfo(exe,arg){CreateNoWindow=true,UseShellExecute=false,RedirectStandardOutput=true})){
 var text=child.StandardOutput.ReadToEnd();child.WaitForExit();return text;
 }}
 static readonly string codexHome=Environment.GetEnvironmentVariable("CODEX_HOME")??Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile),".codex");
 static long Stamp(){
 try{return File.GetLastWriteTimeUtc(Path.Combine(codexHome,"auth.json")).Ticks;}catch{return 0;}
 }
 static long stamp=Stamp(),nextAuth,nextLive;
 static int generation;
 static bool reading,liveOnly;
 static string Cli(){
 foreach(var proc in Process.GetProcessesByName("ChatGPT"))using(proc){
 try{
 string path=proc.MainModule.FileName;
 if(path.IndexOf(@"\WindowsApps\OpenAI.Codex_",StringComparison.OrdinalIgnoreCase)<0)continue;
 string cli=Path.Combine(Path.GetDirectoryName(path),"resources","codex.exe");
 if(File.Exists(cli))return cli;
 }catch{}
 }
 foreach(string dir in (Environment.GetEnvironmentVariable("PATH")??"").Split(new char[] { ';' })){
 try{if(!Path.IsPathRooted(dir))continue;
 string path=Path.Combine(dir,"codex.exe");if(File.Exists(path))return path;}catch{}
 }
 return null;
 }
 class Limit {public double? usedPercent;public int? windowDurationMins;public long? resetsAt;}
 class Limits {public Limit primary,secondary;}
 class Result {public Dictionary<string,Limits> rateLimitsByLimitId;public Limits rateLimits;}
 class Reply {public int? id;public Result result;}
 static Provider ReadLive(string cli){
 var start=new ProcessStartInfo(cli,"app-server"){UseShellExecute=false,CreateNoWindow=true,WorkingDirectory=Environment.GetFolderPath(Environment.SpecialFolder.UserProfile),RedirectStandardInput=true,RedirectStandardOutput=true,RedirectStandardError=true};
 using(var child=Process.Start(start)){
 var watch=Stopwatch.StartNew();
 try{
 child.BeginErrorReadLine();
 child.StandardInput.WriteLine(@"{""id"":1,""method"":""initialize"",""params"":{""clientInfo"":{""name"":""ai_usage_overlay"",""version"":""0.3.19""}}}");
 var parser=new JavaScriptSerializer();
 while(watch.ElapsedMilliseconds<10000){
 var line=child.StandardOutput.ReadLineAsync();
 if(!line.Wait(Math.Max(1,10000-(int)watch.ElapsedMilliseconds))||line.Result==null)break;
 var msg=parser.Deserialize<Reply>(line.Result);
 if(msg.id==1){
 child.StandardInput.WriteLine(@"{""method"":""initialized"",""params"":{}}");
 child.StandardInput.WriteLine(@"{""id"":2,""method"":""account/rateLimits/read"",""params"":null}");
 }else if(msg.id==2&&msg.result!=null){
 Limits limits;
 if(msg.result.rateLimitsByLimitId==null||!msg.result.rateLimitsByLimitId.TryGetValue("codex",out limits))limits=msg.result.rateLimits;
 if(limits==null)return null;
 var rows=new List<Row>();
 foreach(var x in new[]{limits.primary,limits.secondary}){
 if(x==null||!x.usedPercent.HasValue||!x.windowDurationMins.HasValue)continue;
 rows.Add(new Row{used_percent=x.usedPercent,window_minutes=x.windowDurationMins.Value,resets_at=x.resetsAt});
 }
 return new Provider{time=DateTimeOffset.UtcNow.ToUnixTimeSeconds(),rows=rows.ToArray()};
 }else if(msg.id==2)break;
 }
 }finally{
 try{child.StandardInput.Close();}catch{}
 if(!child.WaitForExit(700))child.Kill();
 }
 }
 return null;
 }
 static void AccountChanged(long value){
 stamp=value;generation++;data.Remove("Codex");Rebuild();nextLive=clock.ElapsedMilliseconds+350;
 }
 static bool Accept(int gen,Provider value){
 if(gen!=generation)return false;
 if(value==null)data.Remove("Codex");else data["Codex"]=value;
 Rebuild();return true;
 }
 static async void UpdateCodex(){
 reading=true;
 int gen=generation;
 Provider result=null;
 try{
 string cli=await Task.Run(()=>Cli());
 if(cli!=null){
 liveOnly=true;
 result=await Task.Run(()=>ReadLive(cli));
 }else if(!liveOnly){
 var local=json.Deserialize<Dictionary<string,Provider>>(await Task.Run(()=>Run("--read")));
 Provider candidate;DateTimeOffset recorded;
 if(local.TryGetValue("Codex",out candidate)&&candidate!=null&&DateTimeOffset.TryParse(Convert.ToString(candidate.time),out recorded)&&recorded.UtcDateTime.Ticks>=stamp)result=candidate;
 }
 }catch{}finally{reading=false;}
 long current=Stamp();
 if(stamp!=current){AccountChanged(current);return;}
 if(Accept(gen,result)&&result==null)nextLive=clock.ElapsedMilliseconds+15000;
 }
 static T ReadJson<T>(string name) where T:class {
  try{
   string path=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile),name);
   return new JavaScriptSerializer().Deserialize<T>(File.ReadAllText(path));
  }catch(IOException){}catch(UnauthorizedAccessException){}catch(ArgumentException){}catch(InvalidOperationException){}
  return null;
 }
 static Dictionary<string,Provider> LoadCaches(){
  var result=new Dictionary<string,Provider>();
  result["Claude"]=ReadJson<Provider>(".quotaview-claude.json");
  var ag=ReadJson<Dictionary<string,Provider>>(".ai-overlay-antigravity.json");
  for(int i=2;i<4;i++){
   Provider value;
   result[names[i]]=ag!=null&&ag.TryGetValue(names[i],out value)?value:null;
  }
  return result;
 }
 static async void Refresh(bool sync){
 if(busy)return;
 busy=true;
 try{
 var d=await Task.Run(()=>{if(sync)Run("--sync-ag");return LoadCaches();});
 foreach(var kv in d)data[kv.Key]=kv.Value;
 Rebuild();
 }catch{}finally{busy=false;}
 }
 static Row Get(int i,int col){
 Provider a;if(!data.TryGetValue(names[i],out a)||a==null||a.rows==null)return null;
 return a.rows.FirstOrDefault(r=>r!=null&&r.window_minutes==(col==0?300:10080)&&r.used_percent.HasValue&&(!r.resets_at.HasValue||r.resets_at>now));
 }
 static void Save(){
 try{File.WriteAllText(file,json.Serialize(p));}catch{}
 }
 static void Change(){Save();Rebuild();}
 static ToolStripMenuItem Add(ToolStripItemCollection items,string name,Action act=null,bool check=false){
 var b=new ToolStripMenuItem(name){Checked=check};
 if(act!=null)b.Click+=(s,e)=>{act();Change();};
 items.Add(b);return b;
 }
 static void Slider(ToolStripItemCollection items,string title,int low,int high,int value,Action<int> act){
 var label=Add(items,title+"   "+value);label.Enabled=false;
 var t=new TrackBar{Minimum=low,Maximum=high,Value=value,AutoSize=false,Width=185,Height=28,TickStyle=TickStyle.None,AccessibleName=title};
 t.ValueChanged+=(s,e)=>{act(t.Value);label.Text=title+"   "+t.Value;Rebuild();};
 t.MouseUp+=(s,e)=>Save();t.KeyUp+=(s,e)=>Save();
 items.Add(new ToolStripControlHost(t));
 }
 static void Toggle(List<string> l,string value){if(!l.Remove(value))l.Add(value);}
 [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
 [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] static extern short GetAsyncKeyState(int key);
 [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h,out uint pid);
 static IntPtr chatWindow;
 static long nextMonitor;
 static Rectangle area;
 static Rectangle MonitorArea(long t){
  if(t<nextMonitor&&!area.IsEmpty)return area;
  nextMonitor=t+500;
  Screen chosen=null;
  if(p.monitor=="follow"){
   var front=GetForegroundWindow();
   if(chatWindow==IntPtr.Zero||!IsWindowVisible(chatWindow)||front!=lastFront){
    lastFront=front;
    IntPtr candidate=IntPtr.Zero;
    foreach(var proc in Process.GetProcessesByName("ChatGPT"))using(proc){
     try{
      var h=proc.MainWindowHandle;
      uint pid;GetWindowThreadProcessId(front,out pid);
      if(front!=IntPtr.Zero&&pid==proc.Id&&IsWindowVisible(front)){candidate=front;break;}
      if(h!=IntPtr.Zero&&(candidate==IntPtr.Zero||h==chatWindow||IsIconic(candidate)))candidate=h;
     }catch(InvalidOperationException){}
    }
    chatWindow=candidate;
   }
   if(chatWindow!=IntPtr.Zero)chosen=Screen.FromHandle(chatWindow);
  }else chosen=Screen.AllScreens.FirstOrDefault(s=>s.DeviceName==p.monitor);
  area=(chosen??Screen.PrimaryScreen).WorkingArea;
  return area;
 }
 static IntPtr lastFront;
 static bool InsideMenu(ToolStripDropDown list,Point point){
  if(!list.Visible)return false;
  if(list.Bounds.Contains(point))return true;
  foreach(ToolStripItem item in list.Items){
   var child=item as ToolStripDropDownItem;
   if(child!=null&&child.HasDropDownItems&&InsideMenu(child.DropDown,point))return true;
  }
  return false;
 }
 static long menuClosedAt=-1000;
 static bool mouseDown;
 static bool ButtonDown(){return GetAsyncKeyState(1)<0||GetAsyncKeyState(2)<0||GetAsyncKeyState(4)<0;}
 static void CheckMenu(){
  if(menu==null||!menu.Visible)return;
  bool down=ButtonDown();
  if(GetAsyncKeyState(27)<0||(down&&!mouseDown&&!InsideMenu(menu,Cursor.Position)))menu.Close();
  mouseDown=down;
 }
 public static void Open(){
 if(menu!=null&&menu.Visible){menu.Close();return;}
 if(menu!=null)menu.Dispose();
 menu=new ContextMenuStrip{AutoClose=true};
 var m=menu.Items;
 Add(m,T("Open apps only","Chỉ ứng dụng đang mở"),()=>{p.auto=!p.auto;nextAg=0;},p.auto);
 var ai=Add(m,T("AI visibility","Hiển thị AI")).DropDownItems;
 foreach(int i in Enumerable.Range(0,4))Add(ai,titles[i],()=>{Toggle(p.excluded,names[i]);nextAg=nextLive=0;},!p.excluded.Contains(names[i]));
 var look=Add(m,T("Appearance","Giao diện")).DropDownItems;
 var resetMenu=Add(look,T("Reset on HUD","Đặt lại trên HUD")).DropDownItems;
 Add(resetMenu,T("Countdown","Đếm ngược"),()=>p.reset="countdown",p.reset=="countdown");
 Add(resetMenu,T("Local time","Giờ địa phương"),()=>p.reset="local",p.reset=="local");
 Add(resetMenu,T("Off","Tắt"),()=>p.reset="off",p.reset=="off");
 Add(look,T("Quota glow","Viền sáng theo hạn mức"),()=>{p.glow=!p.glow;preview=0;},p.glow);
 Add(look,T("Preview glow (20s)","Xem thử viền sáng (20 giây)"),()=>preview=clock.ElapsedMilliseconds+20000);
 var mode=Add(look,T("Numbers","Hiển thị")).DropDownItems;
 Add(mode,T("Used","Đã dùng"),()=>p.mode="Used",p.mode=="Used");
 Add(mode,T("Remaining","Còn lại"),()=>p.mode="Remaining",p.mode!="Used");
 Add(look,T("Transparent background","Nền trong suốt"),()=>p.transparent=!p.transparent,p.transparent);
 Slider(look,T("Backdrop blur","Độ mờ nền"),0,100,p.strength,v=>{p.strength=v;p.transparent=false;});
 Slider(look,T("Font size","Cỡ chữ"),9,18,p.fontSize,v=>p.fontSize=v);
 Add(look,T("Reset font size (11)","Đặt lại cỡ chữ (11)"),()=>p.fontSize=11);
 var setup=Add(m,T("Settings","Cài đặt")).DropDownItems;
 Add(setup,T("Start when an AI app opens","Tự chạy khi mở ứng dụng AI"),ToggleStartup,Scheduled());
 var lang=Add(setup,T("Language","Ngôn ngữ")).DropDownItems;
 Add(lang,"English",()=>p.lang="en",p.lang=="en");Add(lang,"Tiếng Việt",()=>p.lang="vi",p.lang=="vi");
 Add(setup,T("Hide near pointer","Ẩn khi con trỏ đến gần"),()=>p.dodge=!p.dodge,p.dodge);
 var monitors=Add(m,T("Monitor","Màn hình")).DropDownItems;
 Add(monitors,T("Follow ChatGPT / Codex","Theo ChatGPT / Codex"),()=>{p.monitor="follow";nextMonitor=0;chatWindow=IntPtr.Zero;},p.monitor=="follow");
 foreach(var screen in Screen.AllScreens.OrderBy(x=>x.DeviceName)){
  string device=screen.DeviceName;
  string label=T("Display ","Màn hình ")+device.Replace(@"\\.\DISPLAY","")
   +" · "+screen.Bounds.Width+" × "+screen.Bounds.Height+(screen.Primary?T(" (primary)"," (chính)"):"");
  Add(monitors,label,()=>{p.monitor=device;nextMonitor=0;},p.monitor==device);
 }
 var pos=Add(m,T("HUD position","Vị trí HUD")).DropDownItems;
 foreach(int i in Enumerable.Range(0,4))Add(pos,T(corners[i],vn[i]),()=>SelectCorner(i),selectedCorner==i);
 Add(m,T("Refresh","Làm mới"),()=>nextLive=nextRead=nextAg=0);
 var times=Add(m,T("Reset times","Giờ đặt lại")).DropDownItems;
 foreach(int i in active){
 var stamp=data[names[i]].time;
 DateTime dt;
 if(stamp is string)DateTime.TryParse((string)stamp,out dt);else dt=DateTimeOffset.FromUnixTimeSeconds(Convert.ToInt64(stamp)).LocalDateTime;
 Add(times,titles[i]+" • "+dt.ToString("dd/MM HH:mm"));
 for(int j=0;j<2;j++){var r=Get(i,j);if(r!=null&&r.resets_at.HasValue)Add(times,(j==0?"  5h   ":"  7d   ")+DateTimeOffset.FromUnixTimeSeconds(r.resets_at.Value).LocalDateTime.ToString("dd/MM HH:mm"));}
 }
 if(times.Count==0)Add(times,T("No usage data","Chưa có dữ liệu"));
 Add(m,hidden?T("Show HUD","Hiện HUD"):T("Hide HUD","Ẩn HUD"),()=>hidden=!hidden);
 Add(m,T("Exit","Thoát"),PauseUntilNextApp);
 menu.Closed+=(s,e)=>{menuClosedAt=clock.ElapsedMilliseconds;Save();};
 mouseDown=ButtonDown();
 menu.Show(Cursor.Position);
 SetForegroundWindow(menu.Handle);
 }
 static Color[] colors={Color.FromArgb(72,227,173),Color.FromArgb(255,202,101),Color.FromArgb(255,110,94)};
 static int Tier(double left){return left<=20?2:left<=40?1:0;}
 static GraphicsPath Round(float x,float y,float w,float h,float radius){
 var path=new GraphicsPath();float d=Math.Min(Math.Min(w,h),radius*2);
 path.AddArc(x,y,d,d,180,90);path.AddArc(x+w-d,y,d,d,270,90);
 path.AddArc(x+w-d,y+h-d,d,d,0,90);path.AddArc(x,y+h-d,d,d,90,90);path.CloseFigure();return path;
 }
 static void Text(Graphics g,string s,int size,Color color,float x,float y){
 using(var f=new Font("Segoe UI",size,FontStyle.Regular,GraphicsUnit.Pixel))
 using(var b=new SolidBrush(color)){
 if(p.transparent)using(var shadow=new SolidBrush(Color.FromArgb(176,5,10,20))){
  g.DrawString(s,f,shadow,x-1,y,StringFormat.GenericTypographic);
  g.DrawString(s,f,shadow,x+1,y,StringFormat.GenericTypographic);
  g.DrawString(s,f,shadow,x,y-1,StringFormat.GenericTypographic);
  g.DrawString(s,f,shadow,x,y+1,StringFormat.GenericTypographic);
 }
 g.DrawString(s,f,b,x,y,StringFormat.GenericTypographic);
 }
 }
 static Bitmap card,frame;static Graphics draw;
 static IntPtr dc,bmp,original;
 static float scale;
 static int width,height,tier;
 static PointF[] points;
 const int layers=10;
 static PointF[][] segments=new PointF[layers][];
 static long nextReset;
 static string ResetText(long end){
 var at=DateTimeOffset.FromUnixTimeSeconds(end).LocalDateTime;
 if(p.reset=="local")return at.Date==DateTime.Today?at.ToString("HH:mm"):at.ToString("dd/MM HH:mm");
 long s=end-now;
 if(s<60){nextReset=Math.Min(nextReset,now+1);return s+T("s"," giây");}
 if(s>=86400){nextReset=Math.Min(nextReset,now+s%3600+1);return s/86400+T("d ","n ")+(s/3600%24)+T("h","g");}
 nextReset=Math.Min(nextReset,now+s%60+1);
 return (s>=3600?s/3600+T("h ","g "):"")+(s/60%60).ToString("00")+T("m","p");
 }
 static long idleSince=-1;
 static bool scanning;
 static async void CheckApps(){
 if(scanning)return;scanning=true;
 try{int mask=await Task.Run(()=>Scan());
 if(mask!=0||menu!=null&&menu.Visible)idleSince=-1;
 else if(idleSince<0)idleSince=clock.ElapsedMilliseconds;
 else if(clock.ElapsedMilliseconds-idleSince>=5000){Application.ExitThread();return;}
 if(mask!=running){if((mask&12)!=0&&(running&12)==0)nextAg=0;if((mask&1)!=0&&(running&1)==0)nextLive=0;running=mask;Rebuild();nextRead=0;}
 }finally{scanning=false;}
 }
 static double[] prev=Enumerable.Repeat(-1.0,8).ToArray(),target=Enumerable.Repeat(-1.0,8).ToArray();
 static long changedAt;
 static bool tween;
 static Pen[,] pens=new Pen[3,layers];
 static bool dirty=true;
 static void Free(){
 if(draw!=null){draw.Dispose();frame.Dispose();card.Dispose();Pane.SelectObject(dc,original);Pane.DeleteObject(bmp);Pane.DeleteDC(dc);draw=null;}
 }
 static void Allocate(int w,int h){
 if(card!=null&&card.Width==w&&card.Height==h)return;
 Free();
 dc=Pane.CreateCompatibleDC(IntPtr.Zero);IntPtr bits;
 var hdr=new int[11];hdr[0]=40;hdr[1]=w;hdr[2]=-h;hdr[3]=0x200001;
 bmp=Pane.CreateDIBSection(dc,hdr,0,out bits,IntPtr.Zero,0);
 original=Pane.SelectObject(dc,bmp);
 frame=new Bitmap(w,h,w*4,PixelFormat.Format32bppPArgb,bits);
 draw=Graphics.FromImage(frame);draw.SmoothingMode=SmoothingMode.AntiAlias;
 card=new Bitmap(w,h,PixelFormat.Format32bppPArgb);
 // Uniform arc length along straight edges and circular corners.
 float r=CornerRadius*scale,x=w-4-2*r,y=h-4-2*r,q=(float)Math.PI*r/2;
 float perimeter=2*x+2*y+4*q;
 points=new PointF[(int)Math.Ceiling(perimeter)];
 for(int i=0;i<points.Length;i++){
 float distance=i*perimeter/points.Length;
 for(int side=0;side<4;side++){
 float length=side%2==0?x:y;
 if(distance<length){
 points[i]=side==0?new PointF(2+r+distance,2):side==1?new PointF(w-2,2+r+distance):side==2?new PointF(w-2-r-distance,h-2):new PointF(2,h-2-r-distance);
 break;
 }
 distance-=length;
 if(distance<q||side==3){
 double angle=(side-1)*Math.PI/2+distance/r;
 points[i]=new PointF((side<2?w-2-r:2+r)+r*(float)Math.Cos(angle),(side==0||side==3?2+r:h-2-r)+r*(float)Math.Sin(angle));break;
 }
 distance-=q;
 }}
 for(int j=0;j<layers;j++)segments[j]=new PointF[(int)((58-j*5.5)*scale)*2+1];
 }
 static void Rebuild(bool animating=false){
 now=DateTimeOffset.UtcNow.ToUnixTimeSeconds();active.Clear();nextReset=now+60;
 for(int i=0;i<4;i++)if(!p.excluded.Contains(names[i])&&(!p.auto||(running&(1<<i))!=0)&&(Get(i,0)!=null||Get(i,1)!=null))active.Add(i);
 dirty=true;if(active.Count==0)return;
 int d=p.fontSize-11,col=74+7*d,first=col+(active.Any(x=>x>=2)?26+2*d:0);
 int extra=p.reset=="off"?0:16+d;
 if(p.reset=="local")col+=10;
 width=26+first+2*col;height=40+2*d+active.Count*(32+2*d+extra);
 Allocate((int)Math.Ceiling(width*scale),(int)Math.Ceiling(height*scale));
 double progress=1;
 if(!animating){
 tween=false;
 for(int k=0;k<8;k++){
 var r=Get(k/2,k%2);double next=r==null?-1:Math.Round(100-r.used_percent.Value,1);
 prev[k]=target[k];target[k]=next;
 if(prev[k]>=0&&next>=0&&prev[k]!=next&&active.Contains(k/2))tween=true;
 }
 changedAt=clock.ElapsedMilliseconds;
 }
 if(tween){
 progress=Math.Min(1,(clock.ElapsedMilliseconds-changedAt)/420.0);
 progress=progress*progress*(3-2*progress);if(progress>=1)tween=false;
 }
 tier=0;
 using(var g=Graphics.FromImage(card)){
 g.Clear(Color.Transparent);g.ScaleTransform(scale,scale);g.SmoothingMode=SmoothingMode.AntiAlias;
 g.TextRenderingHint=System.Drawing.Text.TextRenderingHint.AntiAliasGridFit;
 if(!p.transparent)
 using(var path=Round(1,1,width-2,height-2,CornerRadius))
 using(var brush=new LinearGradientBrush(new Rectangle(0,0,width,height),Color.FromArgb(80+p.strength*14/10,42,59,82),Color.FromArgb(104+p.strength*14/10,12,17,35),65f))
 g.FillPath(brush,path);
 var muted=Color.FromArgb(181,202,222);
 Text(g,p.mode=="Used"?T("USED","ĐÃ DÙNG"):T("REMAINING","CÒN LẠI"),10+d,muted,13,9);
 Text(g,T("5 HOURS","5 GIỜ"),10+d,muted,13+first,9);
 Text(g,T("7 DAYS","7 NGÀY"),10+d,muted,13+first+col,9);
 int y=29+2*d;
 foreach(int i in active){
 Text(g,names[i],13+d,i==0?Color.Aquamarine:i==1?Color.LightSalmon:Color.LightSkyBlue,13,y);
 for(int j=0;j<2;j++){
 var row=Get(i,j);int x=13+first+j*col;
 if(row==null){Text(g,"—",11+d,Color.Gray,x,y);continue;}
 double used=Math.Round(row.used_percent.Value,1),left=Math.Round(100-used,1);
 int level=Tier(left);tier=Math.Max(tier,level);
 Text(g,(p.mode=="Used"?used:left).ToString("0.#")+"%",11+d,Color.White,x,y);
 if(row.resets_at.HasValue){
 long end=row.resets_at.Value;
 nextReset=Math.Min(nextReset,end);
 if(extra>0)Text(g,ResetText(end),10+d,muted,x,y+26+d);
 }
 int slot=i*2+j;
 double start=prev[slot]<0?left:prev[slot];
 float fill=(float)((start+(left-start)*progress)*(col-10)/100);
 using(var bg=Round(x,y+17+d,col-10,6,3))using(var brush=new SolidBrush(Color.FromArgb(72,86,108)))g.FillPath(brush,bg);
 if(fill>0)using(var fg=Round(x,y+17+d,fill,6,3))using(var brush=new SolidBrush(colors[level]))g.FillPath(brush,fg);
 }
 if(extra>0)Text(g,T("Reset","Đặt lại"),10+d,muted,13,y+26+d);
 y+=32+2*d+extra;
 }
 }
 if(!animating&&pane!=null)pane.Blur(p.transparent?0:p.strength);
 }
 static int lastMask=-1;
 static void Paint(long t){
 var a=MonitorArea(t);int mask=0;
 var mouse=Cursor.Position;
 int corner=selectedCorner;
 bool show=!hidden&&active.Count>0;
 if(show){
 var pos=new Point(corner%2==0?a.Left+10:a.Right-card.Width-10,corner<2?a.Top+10:a.Bottom-card.Height-10);
 var rect=new Rectangle(pos,card.Size);rect.Inflate(9,9);
 show=!p.dodge||!rect.Contains(mouse);
 if(show){

 if(!pos.Equals(pane.Tag)){pane.Tag=pos;dirty=true;}
 mask=1<<corner;
 }}
 if(!show&&pane.Visible)pane.Hide();
 if(mask!=lastMask){dirty=true;lastMask=mask;}
 if(mask==0)return;
 if(preview>0&&t>=preview){preview=0;dirty=true;}
 if(!dirty&&!p.glow&&preview==0)return;
 draw.CompositingMode=CompositingMode.SourceCopy;draw.DrawImageUnscaled(card,0,0);
 draw.CompositingMode=CompositingMode.SourceOver;
 if(p.glow||preview>0){
 int color=preview>0?(int)((t+20000-preview)*3/20000):tier;
 double phase=(clock.Elapsed.TotalMilliseconds%4200)*points.Length/4200;
 int idx=(int)phase;float f=(float)(phase-idx);
 for(int j=0;j<layers;j++){
 var seg=segments[j];
 for(int k=0;k<seg.Length;k++){
 int n=(idx+k-seg.Length/2+points.Length)%points.Length;
 PointF u=points[n],v=points[(n+1)%points.Length];
 seg[k]=new PointF(u.X+(v.X-u.X)*f,u.Y+(v.Y-u.Y)*f);
 }
 draw.DrawLines(pens[color,j],seg);
 }}
 draw.Flush();
 pane.PaintAt((Point)pane.Tag,card.Size,dc,scale);
 dirty=false;
 }
 static void Tick(object sender,EventArgs e){
 long t=clock.ElapsedMilliseconds;
 CheckMenu();
 if(signal.WaitOne(0))Open();
 if(t>=nextAuth){nextAuth=t+1000;long current=Stamp();if(current!=stamp)AccountChanged(current);}
 if(!reading&&t>=nextLive&&!p.excluded.Contains("Codex")&&(!p.auto||(running&1)!=0)){
 nextLive=t+60000;UpdateCodex();
 }
 if(t>=nextScan){
 nextScan=t+3000;CheckApps();
 }
 if(now!=0&&DateTimeOffset.UtcNow.ToUnixTimeSeconds()>=nextReset)Rebuild();
 bool sync=t>=nextAg&&(!p.auto||(running&12)!=0)&&(!p.excluded.Contains(names[2])||!p.excluded.Contains(names[3]))&&File.Exists(Path.Combine(Application.StartupPath,"agy.exe"));
 if(!busy&&(t>=nextRead||sync)){nextRead=t+60000;if(sync)nextAg=t+300000;Refresh(sync);}
 if(tween)Rebuild(true);
 Paint(t);
 ((Timer)sender).Interval=menu!=null&&menu.Visible?15:lastMask>0&&(p.glow||preview>0||tween)?30:90;
 }
 [DllImport("user32.dll")]static extern bool SetProcessDPIAware();
 [STAThread]static void Main(string[] args){
 SetProcessDPIAware();Application.EnableVisualStyles();
 bool created;signal=new System.Threading.EventWaitHandle(false,System.Threading.EventResetMode.AutoReset,@"Local\AIUsageTrackerOverlay.OpenSettings",out created);
 if(!created){if(args.Length==0)signal.Set();return;}
 MigrateStartup();
 if(!CanStart(args.Contains("--check-ai")||args.Contains("--wait-for-ai")||args.Contains("--wait-next")))return;
 try{p=json.Deserialize<Pref>(File.ReadAllText(file))??new Pref();}catch{}
 var saved=p.positions;
 SelectCorner(saved==null?-1:Array.IndexOf(corners,saved.LastOrDefault(x=>corners.Contains(x))));
 if(saved==null||saved.Count!=1||saved[0]!=corners[selectedCorner])Save();
 using(var g=Graphics.FromHwnd(IntPtr.Zero))scale=g.DpiX/96f;
 for(int i=0;i<3;i++)for(int j=0;j<layers;j++){
 var pen=new Pen(Color.FromArgb(new[]{10,15,20,28,44,70,124,200,110,215}[j],j>=8?Color.White:colors[i]),new[]{14f,12f,10f,8f,6f,4.5f,3.3f,2.4f,1.8f,1.2f}[j]*scale);
 pen.StartCap=pen.EndCap=LineCap.Round;pens[i,j]=pen;
 }
 pane=new Pane();
 Pane.RegisterHotKey(pane.Handle,51,0x4003,85);
 tray=new NotifyIcon{Text="AI Usage Tracker Overlay · Ctrl+Alt+U",Icon=Icon.ExtractAssociatedIcon(Application.ExecutablePath),Visible=true};
 tray.MouseClick+=(s,e)=>{if((e.Button==MouseButtons.Right||e.Button==MouseButtons.Left)&&clock.ElapsedMilliseconds-menuClosedAt>250)Open();};
 var timer=new Timer{Interval=40};timer.Tick+=Tick;timer.Start();
 try{Application.Run();}finally{tray.Dispose();Free();signal.Dispose();}

 }
}







