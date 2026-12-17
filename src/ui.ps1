$ErrorActionPreference='Stop'
Add-Type -AssemblyName PresentationFramework,System.Windows.Forms,System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class Overlay {
 [StructLayout(LayoutKind.Sequential)] struct Data { public int attr; public IntPtr ptr; public int size; }
 [DllImport("user32.dll")] static extern int SetWindowCompositionAttribute(IntPtr h, ref Data d);
 public static bool Blur(IntPtr h,bool enabled){
  Data d=new Data{attr=19,size=16,ptr=Marshal.AllocHGlobal(16)};
  try{
   Marshal.Copy(new int[]{enabled?3:0,0,0,0},0,d.ptr,4);
   return SetWindowCompositionAttribute(h,ref d)!=0;
  }finally{Marshal.FreeHGlobal(d.ptr);}
 }
 [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h,int i);
 [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr h,int i,int v);
}
"@
$w=New-Object Windows.Window
$w.Title='QuotaView'
$w.WindowStyle='None'
$w.AllowsTransparency=$true
$w.Background='Transparent'
$w.Topmost=$true
$w.ShowActivated=$false
$w.ShowInTaskbar=$false
$w.ResizeMode='NoResize'
$file=Join-Path $env:LOCALAPPDATA 'QuotaView.json'
$pref=@{mode='Remaining';glass=$true;corner='Bottom right'}
try{
 $saved=Get-Content -LiteralPath $file -Raw|ConvertFrom-Json
 if($saved.mode -in 'Used','Remaining'){$pref.mode=$saved.mode}
 if($saved.glass -is [bool]){$pref.glass=$saved.glass}
 if($saved.corner -in 'Top left','Top right','Bottom left','Bottom right'){$pref.corner=$saved.corner}
}catch{}
function savePrefs { $pref|ConvertTo-Json|Set-Content -LiteralPath $file }
function applyGlass {
 $ok=$false
 try{$ok=[Overlay]::Blur($script:handle,$pref.glass)}catch{}
 if($ok -and $pref.glass){
  $b.Background=[Windows.Media.LinearGradientBrush]::new([Windows.Media.ColorConverter]::ConvertFromString('#BD354860'),[Windows.Media.ColorConverter]::ConvertFromString('#D00C1123'),65)
 }else{$b.Background='#FA131C2C'}
 $b.BorderBrush=[Windows.Media.LinearGradientBrush]::new([Windows.Media.Colors]::White,[Windows.Media.ColorConverter]::ConvertFromString('#408EB9D8'),55)
}
$w.Width=246
$w.Height=104
$b=New-Object Windows.Controls.Border
$b.Background='#E9101726'
$b.BorderBrush='#505F7690'
$b.BorderThickness=1
$b.CornerRadius=14
$b.Padding='12,8'
$w.Content=$b
$root=New-Object Windows.Controls.StackPanel
$b.Child=$root
$w.Add_SourceInitialized({
 $h=(New-Object Windows.Interop.WindowInteropHelper($w)).Handle
 [Overlay]::SetWindowLong($h,-20,([Overlay]::GetWindowLong($h,-20) -bor 0x080000A0)) | Out-Null
 $script:handle=$h
 applyGlass
})
function label($parent,$str,$size,$color,$width){
 $l=New-Object Windows.Controls.TextBlock
 $l.Text=$str
 $l.FontSize=$size
 $l.Foreground=$color
 $l.Width=$width
 $parent.Children.Add($l)|Out-Null
}
function line {
 $s=New-Object Windows.Controls.StackPanel
 $s.Orientation='Horizontal'
 $root.Children.Add($s)|Out-Null
 return $s
}
function refresh {
 $data=& $env:QUOTA_EXE --read | Out-String | ConvertFrom-Json
 $root.Children.Clear()
 $s=line
 foreach($t in $pref.mode.ToUpperInvariant(),'5 HOURS','7 DAYS'){label $s $t 10 '#ADBED6' 74}
 $details=@()
 foreach($name in 'Codex','Claude'){
  $accent=if($name -eq 'Codex'){'#58E3C3'}else{'#FFAB82'}
  $s=line
  $s.Margin='0,6,0,0'
  label $s $name 13 $accent 74
  $d=$data.$name
  if(!$d){label $s 'Waiting for data' 13 '#A8B7CD' 126;continue}
  $dt=if($name -eq 'Claude'){[DateTimeOffset]::FromUnixTimeSeconds($d.time).LocalDateTime}else{([DateTimeOffset]$d.time).LocalDateTime}
  $details+="$name  •  "+$dt.ToString('dd/MM HH:mm')
  foreach($n in 300,10080){
   $r=$d.rows | Where-Object {$_.window_minutes -eq $n} | Select-Object -First 1
   $cell=New-Object Windows.Controls.StackPanel
   $cell.Width=74
   $s.Children.Add($cell)|Out-Null
   $reset=[DateTimeOffset]::FromUnixTimeSeconds([long]$r.resets_at).LocalDateTime
   if($null -eq $r.used_percent -or ($r.resets_at -and $reset -le (Get-Date))){label $cell '—' 14 Gray 74;continue}
   $p=[math]::Round([double]$r.used_percent,1)
   $color=if($p -ge 80){'#FF7777'}elseif($p -ge 60){'#FFCA65'}else{'#48E3AD'}
   if($pref.mode -eq "Remaining"){$p=[math]::Round(100-$p,1)}
   label $cell "$p%" 12 White 74
   $track=New-Object Windows.Controls.Border
   $track.Margin='0,3,10,0'
   $track.Height=5
   $track.CornerRadius=2.5
   $track.Background='#38465B'
   $bar=New-Object Windows.Controls.Border
   $bar.HorizontalAlignment='Left'
   $bar.Background=$color
   $bar.CornerRadius=2.5
   $bar.Width=64*[math]::Min(1,[math]::Max(0,$p/100))
   $track.Child=$bar
   $cell.Children.Add($track)|Out-Null
   if($r.resets_at){$details+="   "+($n/60)+"h   →   "+$reset.ToString('dd/MM HH:mm')}
  }
 }
 $info.Text=if($details.Count){$details -join [Environment]::NewLine}else{'No data'}
}
function place($corner){
 $a=[Windows.SystemParameters]::WorkArea
 $w.Left=if($corner -like '*right'){$a.Right-$w.Width-14}else{$a.Left+14}
 $w.Top=if($corner -like 'Top*'){$a.Top+14}else{$a.Bottom-$w.Height-14}
}
$tray=New-Object Windows.Forms.NotifyIcon
$tray.Icon=[Drawing.SystemIcons]::Information
$tray.Text='QuotaView • AI limits'
$m=New-Object Windows.Forms.ContextMenuStrip
$tray.ContextMenuStrip=$m
$info=$m.Items.Add('Data')
$used=$m.Items.Add('Used')
$remaining=$m.Items.Add('Remaining')
foreach($item in $used,$remaining){
 $item.Checked=$item.Text -eq $pref.mode
 $item.Add_Click({
  $pref.mode=$this.Text
  $used.Checked=$pref.mode -eq 'Used'
  $remaining.Checked=!$used.Checked
  savePrefs
  refresh
 })
}
$glass=$m.Items.Add('Glass blur')
$glass.Checked=$pref.glass
$glass.Add_Click({$pref.glass=!$pref.glass;$glass.Checked=$pref.glass;applyGlass;savePrefs})
foreach($c in 'Top right','Top left','Bottom right','Bottom left'){
 $m.Items.Add($c).Add_Click({$pref.corner=$this.Text;place $this.Text;savePrefs})
}
$m.Items.Add('Refresh').Add_Click({refresh})
$m.Items.Add('Hide / Show').Add_Click({$w.Visibility=if($w.IsVisible){'Hidden'}else{'Visible'}})
$m.Items.Add('Exit').Add_Click({$w.Close()})
place $pref.corner
refresh
$timer=New-Object Windows.Threading.DispatcherTimer
$timer.Interval=[TimeSpan]::FromMinutes(1)
$timer.Add_Tick({refresh})
$timer.Start()
$w.Add_Closed({$w.Dispatcher.InvokeShutdown()})
$tray.Visible=$true
try{$w.Show();[Windows.Threading.Dispatcher]::Run()}finally{$tray.Dispose()}


