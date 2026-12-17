$ErrorActionPreference='Stop'
Add-Type -AssemblyName PresentationFramework,System.Windows.Forms,System.Drawing
Add-Type -ReferencedAssemblies System.Drawing @"
using System;
using System.Runtime.InteropServices;
public class Overlay {
 [DllImport("user32.dll")] public static extern bool GetCursorPos(out System.Drawing.Point pt);
 [StructLayout(LayoutKind.Sequential)] struct Data { public int attr; public IntPtr ptr; public int size; }
 [DllImport("user32.dll")] static extern int SetWindowCompositionAttribute(IntPtr h, ref Data d);
 public static bool Blur(IntPtr h,int level){
  Data d=new Data{attr=19,size=16,ptr=Marshal.AllocHGlobal(16)};
  try{
   Marshal.Copy(new int[]{level==0?0:(level==1?3:4),0,level==3?unchecked((int)0xAA20170F):0x4520170F,0},0,d.ptr,4);
   return SetWindowCompositionAttribute(h,ref d)!=0;
  }finally{Marshal.FreeHGlobal(d.ptr);}
 }
 [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h,int i);
 [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr h,int i,int v);
}
"@
$title='AI Usage Tracker Overlay'
$file=Join-Path $env:LOCALAPPDATA 'AIUsageTrackerOverlay.json'
$corners='Top left','Top right','Bottom left','Bottom right'
$pref=@{mode='Remaining';level=0;positions=@('Bottom right');dodge=$true}
try{
 $saved=Get-Content -LiteralPath $file -Raw|ConvertFrom-Json
 if($saved.mode -in 'Used','Remaining'){$pref.mode=$saved.mode}
 if($saved.level -in 0,1,2,3){$pref.level=[int]$saved.level}
 if($saved.dodge -is [bool]){$pref.dodge=$saved.dodge}
 $selected=@($corners|Where-Object {$_ -in $saved.positions})
 if($selected.Count){$pref.positions=$selected}
}catch{}
function savePrefs {$pref|ConvertTo-Json|Set-Content -LiteralPath $file}
$views=@{}
$state=@{hidden=$false;data=$null}
foreach($corner in $corners){
 $w=New-Object Windows.Window
 $w.Title="$title - $corner"
 $w.WindowStyle='None'
 $w.AllowsTransparency=$true
 $w.Background='Transparent'
 $w.Topmost=$true
 $w.ShowActivated=$false
 $w.ShowInTaskbar=$false
 $w.ResizeMode='NoResize'
 $w.Width=178
 $w.Height=26
 $b=New-Object Windows.Controls.Border
 $b.CornerRadius=7
 $b.Padding='5,2'
 $w.Content=$b
 $root=New-Object Windows.Controls.StackPanel
 $b.Child=$root
 $helper=New-Object Windows.Interop.WindowInteropHelper($w)
 $h=$helper.EnsureHandle()
 [Overlay]::SetWindowLong($h,-20,([Overlay]::GetWindowLong($h,-20) -bor 0x080000A0))|Out-Null
 $views[$corner]=@{window=$w;handle=$h;root=$root}
}
function visibility {
 $pt=New-Object Drawing.Point
 [Overlay]::GetCursorPos([ref]$pt)|Out-Null
 $a=[Windows.SystemParameters]::WorkArea
 foreach($corner in $corners){
  $v=$views[$corner]
  $w=$v.window
  $show=!$state.hidden -and $corner -in $pref.positions
  if($show){
   $x=if($corner -like '*right'){$a.Right-$w.Width-8}else{$a.Left+8}
   $y=if($corner -like 'Top*'){$a.Top+8}else{$a.Bottom-$w.Height-8}
   if($w.Left -ne $x){$w.Left=$x}
   if($w.Top -ne $y){$w.Top=$y}
   $scale=[Windows.Media.VisualTreeHelper]::GetDpi($w)
   $mx=$pt.X/$scale.DpiScaleX
   $my=$pt.Y/$scale.DpiScaleY
   if($pref.dodge -and $mx -ge $x-7 -and $mx -le $x+$w.Width+7 -and $my -ge $y-7 -and $my -le $y+$w.Height+7){$show=$false}
  }
  if($show -and !$w.IsVisible){$w.Show()}
  if(!$show -and $w.IsVisible){$w.Hide()}
 }
}
function label($parent,$str,$color,$width){
 $l=New-Object Windows.Controls.TextBlock
 $l.Text=$str
 $l.FontSize=11
 $l.FontWeight='SemiBold'
 $l.Foreground=$color
 $l.Width=$width
 $shadow=New-Object Windows.Media.Effects.DropShadowEffect
 $shadow.BlurRadius=3
 $shadow.ShadowDepth=1
 $l.Effect=$shadow
 $parent.Children.Add($l)|Out-Null
}
function render {
 $details=@()
 foreach($v in $views.Values){
  $root=$v.root
  $root.Children.Clear()
  $w=$v.window
  $ok=$false
  try{$ok=[Overlay]::Blur($v.handle,$pref.level)}catch{}
  $w.Content.Background=@('Transparent','#66101A29','#88101A29','#AF101A29')[$pref.level]
  if(!$ok -and $pref.level){$w.Content.Background='#CC101A29'}
  foreach($name in 'Codex','Claude'){
   $d=$state.data.$name
   if(!$d){continue}
   $s=New-Object Windows.Controls.StackPanel
   $s.Orientation='Horizontal'
   $s.Height=22
   $root.Children.Add($s)|Out-Null
   $accent=if($name -eq 'Codex'){'#61F5D4'}else{'#FFBC92'}
   label $s $name $accent 44
   $dt=if($name -eq 'Claude'){[DateTimeOffset]::FromUnixTimeSeconds($d.time).LocalDateTime}else{([DateTimeOffset]$d.time).LocalDateTime}
   $details+="$name  "+$dt.ToString('dd/MM HH:mm')
   foreach($n in 300,10080){
    $r=$d.rows|Where-Object {$_.window_minutes -eq $n}|Select-Object -First 1
    $cell=New-Object Windows.Controls.StackPanel
    $cell.Width=62
    $s.Children.Add($cell)|Out-Null
    $reset=[DateTimeOffset]::FromUnixTimeSeconds([long]$r.resets_at).LocalDateTime
    $key=if($n -eq 300){'5h'}else{'7d'}
    if($null -eq $r.used_percent -or ($r.resets_at -and $reset -le (Get-Date))){label $cell "$key  --" White 62;continue}
    $p=[math]::Round([double]$r.used_percent,1)
    $color=if($p -ge 80){'#FF7777'}elseif($p -ge 60){'#FFCA65'}else{'#48E3AD'}
    if($pref.mode -eq 'Remaining'){$p=[math]::Round(100-$p,1)}
    label $cell "$key  $p%" White 62
    $track=New-Object Windows.Controls.Border
    $track.Margin='0,1,7,0'
    $track.Height=2
    $track.Background='#80525C6F'
    $bar=New-Object Windows.Controls.Border
    $bar.HorizontalAlignment='Left'
    $bar.Background=$color
    $bar.Width=55*[math]::Min(1,[math]::Max(0,$p/100))
    $track.Child=$bar
    $cell.Children.Add($track)|Out-Null
    if($r.resets_at){$details+="  $key reset "+$reset.ToString('dd/MM HH:mm')}
   }
  }
  if(!$root.Children.Count){label $root 'Waiting for usage data' White 166}
  $w.Height=4+22*$root.Children.Count
 }
 $info.Text=if($details.Count){($details|Select-Object -Unique) -join [Environment]::NewLine}else{'No usage data'}
 foreach($i in $places.DropDownItems){$i.Checked=$i.Text -in $pref.positions}
 foreach($i in $blur.DropDownItems){$i.Checked=$i.Tag -eq $pref.level}
 foreach($i in $mode.DropDownItems){$i.Checked=$i.Text -eq $pref.mode}
 $dodge.Checked=$pref.dodge
 $mode.Text="Display • "+$pref.mode
 visibility
}
function refresh {
 $state.data=& $env:QUOTA_EXE --read | Out-String | ConvertFrom-Json
 render
}
$tray=New-Object Windows.Forms.NotifyIcon
$tray.Icon=[Drawing.SystemIcons]::Information
$tray.Text=$title
$m=New-Object Windows.Forms.ContextMenuStrip
$tray.ContextMenuStrip=$m
$info=$m.Items.Add('Usage')
$mode=$m.Items.Add('Display')
foreach($t in 'Used','Remaining'){$mode.DropDownItems.Add($t).Add_Click({$pref.mode=$this.Text;savePrefs;render})}
$blur=$m.Items.Add('Backdrop blur')
foreach($t in 'Off - text only','Light - blur','Medium - acrylic','Strong - dark acrylic'){
 $i=$blur.DropDownItems.Add($t)
 $i.Tag=$blur.DropDownItems.Count-1
 $i.Add_Click({$pref.level=$this.Tag;savePrefs;render})
}
$places=$m.Items.Add('Corners')
foreach($c in $corners){
 $places.DropDownItems.Add($c).Add_Click({
  $key=$this.Text
  if($key -in $pref.positions){
   if($pref.positions.Count -gt 1){$pref.positions=@($pref.positions|Where-Object {$_ -ne $key})}
  }else{$pref.positions+=@($key)}
  savePrefs;render
 })
}
$m.Items.Add('All four corners').Add_Click({$pref.positions=@($corners);savePrefs;render})
$m.Items.Add('Bottom right only').Add_Click({$pref.positions=@('Bottom right');savePrefs;render})
$dodge=$m.Items.Add('Hide near pointer')
$dodge.Add_Click({$pref.dodge=!$pref.dodge;savePrefs;render})
$m.Items.Add('Refresh').Add_Click({refresh})
$m.Items.Add('Hide / Show').Add_Click({$state.hidden=!$state.hidden;visibility})
$m.Items.Add('Exit').Add_Click({[Windows.Threading.Dispatcher]::CurrentDispatcher.InvokeShutdown()})
refresh
$timer=New-Object Windows.Threading.DispatcherTimer
$timer.Interval=[TimeSpan]::FromMinutes(1)
$timer.Add_Tick({refresh})
$timer.Start()
$hover=New-Object Windows.Threading.DispatcherTimer
$hover.Interval=[TimeSpan]::FromMilliseconds(90)
$hover.Add_Tick({visibility})
$hover.Start()
$tray.Visible=$true
try{[Windows.Threading.Dispatcher]::Run()}finally{$tray.Dispose()}
