$ErrorActionPreference='Stop'
$created=$false
$signal=[Threading.EventWaitHandle]::new($false,[Threading.EventResetMode]::AutoReset,'Local\AIUsageTrackerOverlay.OpenSettings',[ref]$created)
if(!$created){$signal.Set()|Out-Null;$signal.Dispose();exit}
Add-Type -AssemblyName PresentationFramework,System.Windows.Forms,System.Drawing
Add-Type -ReferencedAssemblies System.Drawing @"
using System;
using System.Runtime.InteropServices;
public class Overlay {
 [DllImport("user32.dll")] public static extern bool RegisterHotKey(IntPtr h,int id,uint mods,uint key);
 [DllImport("user32.dll")] public static extern bool UnregisterHotKey(IntPtr h,int id);
 [DllImport("user32.dll")] public static extern bool GetCursorPos(out System.Drawing.Point pt);
 [StructLayout(LayoutKind.Sequential)] struct Data { public int attr; public IntPtr ptr; public int size; }
 [DllImport("user32.dll")] static extern int SetWindowCompositionAttribute(IntPtr h, ref Data d);
 public static bool Blur(IntPtr h,int level){
  Data d=new Data{attr=19,size=16,ptr=Marshal.AllocHGlobal(16)};
  try{
   Marshal.Copy(new int[]{level==0?0:(level<=50?3:4),0,((level*2)<<24)|0x20170F,0},0,d.ptr,4);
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
$vi=@{
 'Quota glow'='Viền sáng theo hạn mức'; 'Preview glow (20s)'='Xem thử viền sáng (20 giây)'
 'Open apps only'='Chỉ ứng dụng đang mở';'Appearance'='Giao diện';'Settings'='Cài đặt';'Reset times'='Giờ đặt lại';'Show HUD'='Hiện HUD';'Hide HUD'='Ẩn HUD'
 'Remaining'='Còn lại'; 'Used'='Đã dùng'; '5 HOURS'='5 GIỜ'; '7 DAYS'='7 NGÀY'
 'AI visibility'='Hiển thị AI'; 'Language'='Ngôn ngữ'; 'Numbers'='Hiển thị'; 'No usage data'='Chưa có dữ liệu'
 'Backdrop blur'='Độ mờ nền'; 'Font size'='Cỡ chữ'; 'Reset font size (11)'='Đặt lại cỡ chữ (11)'
 'Corners'='Vị trí'; 'Top left'='Trên bên trái'; 'Top right'='Trên bên phải'
 'Bottom left'='Dưới bên trái'; 'Bottom right'='Dưới bên phải'
 'All four corners'='Cả bốn góc'; 'Bottom right only'='Chỉ góc dưới bên phải'
 'Hide near pointer'='Ẩn khi con trỏ đến gần'; 'Refresh'='Làm mới'
 'Hide / Show'='Ẩn / Hiện'; 'Exit'='Thoát'
}
function trLabel($key){
 if($pref.lang -eq 'vi' -and $vi.ContainsKey($key)){return $vi[$key]}
 return $key
}
function translateMenu {
 foreach($item in $localized){$item.Text=trLabel $item.Tag}
 foreach($item in $language.DropDownItems){$item.Checked=$item.Tag -eq $pref.lang}
 $slider.AccessibleName=trLabel 'Backdrop blur'
 $fontSlider.AccessibleName=trLabel 'Font size'
 $blur.Text="$(trLabel 'Backdrop blur')   $($pref.strength)%"
 $fontTitle.Text="$(trLabel 'Font size')   $($pref.fontSize)"
}
$providers='Codex','Claude','AG Gemini','AG C/GPT'
$providerNames=@{'Codex'='Codex';'Claude'='Claude Code';'AG Gemini'='Antigravity · Gemini';'AG C/GPT'='Antigravity · Claude / GPT'}
$pref=@{glow=$true;auto=$true;excluded=@();lang='en';mode='Remaining';strength=50;fontSize=11;positions=@('Bottom right');dodge=$true}
try{
 $saved=Get-Content -LiteralPath $file -Raw|ConvertFrom-Json
 if($saved.glow -is [bool]){$pref.glow=$saved.glow}
 if($saved.auto -is [bool]){$pref.auto=$saved.auto}
 $pref.excluded=@($providers|Where-Object {$_ -in $saved.excluded})
 if($saved.lang -in 'vi','en'){$pref.lang=$saved.lang}
 if($saved.mode -in 'Used','Remaining'){$pref.mode=$saved.mode}
 if($null -ne $saved.fontSize){$pref.fontSize=[math]::Max(9,[math]::Min(18,[int]$saved.fontSize))}
 if($null -ne $saved.strength){$pref.strength=[math]::Max(0,[math]::Min(100,[int]$saved.strength))}elseif($saved.level -in 0,1,2,3){$pref.strength=@(0,50,70,95)[$saved.level]}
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
 $grid=New-Object Windows.Controls.Grid
 $b.Child=$grid
 $grid.Children.Add($root)|Out-Null
 $rim=New-Object Windows.Controls.Canvas
 $rim.IsHitTestVisible=$false
 $rim.Margin='-13,-9'
 $grid.Children.Add($rim)|Out-Null
 $helper=New-Object Windows.Interop.WindowInteropHelper($w)
 $h=$helper.EnsureHandle()
 [Overlay]::SetWindowLong($h,-20,([Overlay]::GetWindowLong($h,-20) -bor 0x080000A0))|Out-Null
 $views[$corner]=@{window=$w;handle=$h;root=$root;rim=$rim}
}
function updateRim($v,$severity){
 $enabled=$severity -ne 'off'
 $rim=$v.rim
 $w=$v.window
 $signature=if($enabled){"$severity/$($w.Width)/$($w.Height)"}else{'off'}
 if($signature -eq $v.signature){return}
 $v.signature=$signature
 foreach($shape in $rim.Children){$shape.Stroke.BeginAnimation([Windows.Media.RadialGradientBrush]::CenterProperty,$null);$shape.Stroke.BeginAnimation([Windows.Media.RadialGradientBrush]::GradientOriginProperty,$null)}
 $rim.Children.Clear()
 if(!$enabled){return}
 $width=$w.Width-4
 $height=$w.Height-4
 $palette=if($severity -eq 'red'){
  '#BFFF433C','#FFFF5445','#FFFF966A','#FFFFF5D4'
 }elseif($severity -eq 'green'){
  '#9133E5AB','#DD32DBA1','#FF65F5C4','#FFDAFFF4'
 }else{
  '#BFFFAD14','#FFFFBC29','#FFFFD769','#FFFFF7C8'
 }
 $geometry=[Windows.Media.RectangleGeometry]::new([Windows.Rect]::new(2,2,$width,$height),12,12)
 $geometry=$geometry.GetFlattenedPathGeometry()
 $geometry.Freeze()
 foreach($layer in @(
  @(7.0,98.0,$palette[0],10),
  @(3.0,82.0,$palette[1],4),
  @(2.0,52.0,$palette[2],0),
  @(1.5,24.0,$palette[3],0)
 )){
  $path=New-Object Windows.Shapes.Path
  $path.Data=$geometry
  $path.StrokeThickness=$layer[0]
  $light=New-Object Windows.Media.RadialGradientBrush
  $light.MappingMode='Absolute'
  $light.RadiusX=$layer[1]*0.7
  $light.RadiusY=[math]::Min($height*0.8,$light.RadiusX)
  $color=[Windows.Media.ColorConverter]::ConvertFromString($layer[2])
  $light.GradientStops.Add([Windows.Media.GradientStop]::new($color,0.25))
  $color.A=0
  $light.GradientStops.Add([Windows.Media.GradientStop]::new($color,1))
  $path.Stroke=$light
  if($layer[3]){
   $fx=New-Object Windows.Media.Effects.BlurEffect
   $fx.Radius=$layer[3]
   $path.Effect=$fx
  }
  $rim.Children.Add($path)|Out-Null
  $move=New-Object Windows.Media.Animation.PointAnimationUsingPath
  $move.PathGeometry=$geometry
  $move.Duration=[Windows.Duration]::new([TimeSpan]::FromSeconds(3.6))
  $move.RepeatBehavior=[Windows.Media.Animation.RepeatBehavior]::Forever
  $light.BeginAnimation([Windows.Media.RadialGradientBrush]::CenterProperty,$move)
  $light.BeginAnimation([Windows.Media.RadialGradientBrush]::GradientOriginProperty,$move)
 }
}
function visibility {
 $pt=New-Object Drawing.Point
 [Overlay]::GetCursorPos([ref]$pt)|Out-Null
 $a=[Windows.SystemParameters]::WorkArea
 foreach($corner in $corners){
  $v=$views[$corner]
  $w=$v.window
  $show=$state.hasData -and !$state.hidden -and $corner -in $pref.positions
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
  $severity='off'
  if($show){
   if($state.preview){$severity=$state.preview}
   elseif($pref.glow){$severity=$v.alert}
  }
  updateRim $v $severity
  if($show -and !$w.IsVisible){$w.Show()}
  if(!$show -and $w.IsVisible){$w.Hide()}
 }
}
function label($parent,$str,$size,$color,$width){
 $l=New-Object Windows.Controls.TextBlock
 $l.Text=$str
 $l.FontSize=$size+($pref.fontSize-11)
 $l.Foreground=$color
 $l.Width=$width+$extra
 $parent.Children.Add($l)|Out-Null
}
function line {
 $s=New-Object Windows.Controls.StackPanel
 $s.Orientation='Horizontal'
 $root.Children.Add($s)|Out-Null
 return $s
}
function applyBackdrop($view){
 $amount=$pref.strength
 $ok=$false
 try{$ok=[Overlay]::Blur($view.handle,$amount)}catch{}
 $panel=$view.window.Content
 if(!$ok){$panel.Background='#EB131C2C';return}
 $alpha=[byte](80+1.4*$amount)
 $start=[Windows.Media.Color]::FromArgb($alpha,42,59,82)
 $end=[Windows.Media.Color]::FromArgb([byte]($alpha+24),12,17,35)
 $panel.Background=[Windows.Media.LinearGradientBrush]::new($start,$end,65)
}
function runningApps {
 $running=@()
 foreach($proc in (Get-Process -Name ChatGPT,Codex,Claude,Antigravity,agy -ErrorAction SilentlyContinue)){
  try{
   $window=$proc.MainWindowHandle -ne [IntPtr]::Zero
   $path=$proc.Path
   switch($proc.ProcessName){
    'ChatGPT' {if($window -and $path -like '*OpenAI.Codex*'){$running+='Codex'}}
    'Codex' {if($window -or ($path -and $path -notlike '*\resources\codex.exe')){$running+='Codex'}}
    'Claude' {if($window -or ($path -and $path -notlike '*\WindowsApps\*' -and $path -notlike '*\AppData\Local\AnthropicClaude\*' -and $path -notlike '*\Programs\Claude\*')){$running+='Claude'}}
    'Antigravity' {if($window){$running+='AG Gemini','AG C/GPT'}}
    'agy' {if($path -and $path -ne (Join-Path (Split-Path $env:QUOTA_EXE) 'agy.exe')){$running+='AG Gemini','AG C/GPT'}}
   }
  }catch{}
 }
 $running|Sort-Object -Unique
}
function updateApps {
 $current=@(runningApps)
 if(($current -join ',') -eq ($state.running -join ',')){return}
 $opened='AG Gemini' -in $current -and 'AG Gemini' -notin $state.running
 $state.running=$current
 if($pref.auto){refresh;if($opened){syncAntigravity}}
}
function render {
 $delta=$pref.fontSize-11
 $extra=7*$delta
 $details=@()
 $now=[DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
 $active=@(foreach($provider in $providers){
  if(($pref.auto -and $provider -notin $state.running) -or $provider -in $pref.excluded){continue}
  $valid=$state.data.$provider.rows|Where-Object {
   $_.window_minutes -in 300,10080 -and $null -ne $_.used_percent -and (!$_.resets_at -or $_.resets_at -gt $now)
  }
  if($valid){$provider}
 })
 foreach($option in $ai.DropDownItems){$option.Checked=$option.Tag -notin $pref.excluded}
 $state.hasData=$active.Count -gt 0
 foreach($v in $views.Values){
  $v.alert='green'
  $nextBars=@{}
  if(!$v.bars){$v.bars=@{}}
  $root=$v.root
  $root.Children.Clear()
  $w=$v.window
  $wide=if($active -like 'AG *'){26+$delta*2}else{0}
  $w.Width=248+3*$extra+$wide
  $w.Height=40+2*$delta+(32+2*$delta)*$active.Count
  $w.Content.BorderBrush=[Windows.Media.LinearGradientBrush]::new([Windows.Media.Colors]::White,[Windows.Media.ColorConverter]::ConvertFromString('#408EB9D8'),55)
  applyBackdrop $v
 $root.Children.Clear()
 $s=line
 label $s (trLabel $pref.mode).ToUpperInvariant() 10 '#ADBED6' (74+$wide)
 foreach($t in (trLabel '5 HOURS'),(trLabel '7 DAYS')){label $s $t 10 '#ADBED6' 74}

 foreach($name in $active){
  $accent=if($name -eq 'Codex'){'#58E3C3'}elseif($name -eq 'Claude'){'#FFAB82'}else{'#98BCFF'}
  $s=line
  $s.Margin='0,6,0,0'
  label $s $name 13 $accent (74+$wide)
  $d=$state.data.$name

  $dt=if($name -ne 'Codex'){[DateTimeOffset]::FromUnixTimeSeconds($d.time).LocalDateTime}else{([DateTimeOffset]$d.time).LocalDateTime}
  $details+="$($providerNames[$name])  •  "+$dt.ToString('dd/MM HH:mm')
  foreach($n in 300,10080){
   $r=$d.rows | Where-Object {$_.window_minutes -eq $n} | Select-Object -First 1
   $cell=New-Object Windows.Controls.StackPanel
   $cell.Width=74+$extra
   $s.Children.Add($cell)|Out-Null
   $reset=[DateTimeOffset]::FromUnixTimeSeconds([long]$r.resets_at).LocalDateTime
   if($null -eq $r.used_percent -or ($r.resets_at -and $reset -le (Get-Date))){label $cell '—' 14 Gray 74;continue}
   $p=[math]::Round([double]$r.used_percent,1)
   $color=if($p -ge 80){'#FF7777'}elseif($p -ge 60){'#FFCA65'}else{'#48E3AD'}
   $left=[math]::Round(100-[math]::Max(0.0,[math]::Min(100.0,$p)),1)
   if($left -le 20){$v.alert='red'}
   elseif($left -le 40 -and $v.alert -ne 'red'){$v.alert='amber'}
   $number=if($pref.mode -eq 'Remaining'){$left}else{$p}
   label $cell "$number%" 11 White 74
   $track=New-Object Windows.Controls.Border
   $track.Margin='0,3,10,0'
   $track.Height=6
   $track.CornerRadius=3
   $track.Background='#48566C'
   $bar=New-Object Windows.Controls.Border
   $bar.HorizontalAlignment='Left'
   $bar.CornerRadius=3
   $bar.Width=(64.0+$extra)*$left/100
   $brush=[Windows.Media.SolidColorBrush]::new([Windows.Media.ColorConverter]::ConvertFromString($color))
   $bar.Background=$brush
   $id="$name-$n"
   $old=$v.bars[$id]
   if($old -and $w.IsVisible -and $old.Width -ne $bar.Width){
    $duration=[Windows.Duration]::new([TimeSpan]::FromMilliseconds(420))
    $ease=New-Object Windows.Media.Animation.CubicEase
    $ease.EasingMode='EaseInOut'
    $motion=[Windows.Media.Animation.DoubleAnimation]::new($old.Width,$bar.Width,$duration)
    $motion.EasingFunction=$ease
    $motion.FillBehavior='Stop'
    $bar.BeginAnimation([Windows.FrameworkElement]::WidthProperty,$motion)
    $fade=[Windows.Media.Animation.ColorAnimation]::new($old.Background.Color,$brush.Color,$duration)
    $fade.EasingFunction=$ease
    $fade.FillBehavior='Stop'
    $brush.BeginAnimation([Windows.Media.SolidColorBrush]::ColorProperty,$fade)
   }
   $nextBars[$id]=$bar
   $track.Child=$bar
   $cell.Children.Add($track)|Out-Null
   if($r.resets_at){$details+="   "+($n/60)+"h   →   "+$reset.ToString('dd/MM HH:mm')}
  }
 }

   $v.bars=$nextBars
 }
 $autoItem.Checked=$pref.auto
 $toggle.Text=if($state.hidden){trLabel 'Show HUD'}else{trLabel 'Hide HUD'}
 $info.Text=if($details.Count){($details|Select-Object -Unique) -join [Environment]::NewLine}else{trLabel 'No usage data'}
 foreach($i in $places.DropDownItems){$i.Checked=$i.Tag -in $pref.positions}

 foreach($i in $mode.DropDownItems){$i.Checked=$i.Tag -eq $pref.mode}
 $dodge.Checked=$pref.dodge
 $mode.Text="$(trLabel 'Numbers') • $(trLabel $pref.mode)"
 visibility
}
function syncAntigravity {
 if($pref.auto -and 'AG Gemini' -notin $state.running){return}
 if($state.job -or (('AG Gemini' -in $pref.excluded) -and ('AG C/GPT' -in $pref.excluded))){return}
 if(!(Test-Path -LiteralPath (Join-Path (Split-Path $env:QUOTA_EXE) 'agy.exe'))){return}
 $state.job=Start-Process -FilePath $env:QUOTA_EXE -ArgumentList '--sync-ag' -WindowStyle Hidden -PassThru
 $poll.Start()
}
$poll=New-Object Windows.Threading.DispatcherTimer
$poll.Interval=[TimeSpan]::FromSeconds(1)
$poll.Add_Tick({
 if($state.job.HasExited){
  $poll.Stop()
  $state.job.Dispose()
  $state.job=$null
  refresh
 }
})
$agTimer=New-Object Windows.Threading.DispatcherTimer
$agTimer.Interval=[TimeSpan]::FromMinutes(5)
$agTimer.Add_Tick({syncAntigravity})
$agTimer.Start()
function refresh {
 $state.data=& $env:QUOTA_EXE --read | Out-String | ConvertFrom-Json
 render
}
$tray=New-Object Windows.Forms.NotifyIcon
$tray.Icon=[Drawing.SystemIcons]::Information
$tray.Text=$title
function openSettings {
 $m.Show([Windows.Forms.Cursor]::Position)
}
$tray.Add_DoubleClick({openSettings})
$m=New-Object Windows.Forms.ContextMenuStrip
$tray.ContextMenuStrip=$m
$m.Font=[Drawing.Font]::new('Segoe UI',9)
$autoItem=$m.Items.Add('Open apps only')
$autoItem.Add_Click({$pref.auto=!$pref.auto;savePrefs;refresh;syncAntigravity})
$ai=$m.Items.Add('AI visibility')
foreach($provider in $providers){
 $entry=$ai.DropDownItems.Add($providerNames[$provider])
 $entry.Tag=$provider
 $entry.Add_Click({
  $key=$this.Tag
  if($key -in $pref.excluded){$pref.excluded=@($pref.excluded|Where-Object {$_ -ne $key})}
  else{$pref.excluded+=@($key)}
  savePrefs
  render
 })
}
$look=$m.Items.Add('Appearance')
$previewTimer=New-Object Windows.Threading.DispatcherTimer
$previewTimer.Interval=[TimeSpan]::FromMilliseconds(6667)
$previewTimer.Add_Tick({
 if($state.preview -eq 'green'){$state.preview='amber'}
 elseif($state.preview -eq 'amber'){$state.preview='red'}
 else{$previewTimer.Stop();$state.preview=$null}
 visibility
})
function previewRim {
 $previewTimer.Stop()
 $state.preview='green'
 $previewTimer.Start()
 visibility
}
$glowItem=$look.DropDownItems.Add('Quota glow')
$glowItem.Checked=$pref.glow
$glowItem.Add_Click({$pref.glow=!$pref.glow;$glowItem.Checked=$pref.glow;$previewTimer.Stop();$state.preview=$null;savePrefs;visibility})
$look.DropDownItems.Add('Preview glow (20s)').Add_Click({previewRim})
$settings=$m.Items.Add('Settings')
$language=$settings.DropDownItems.Add('Language')
foreach($code in 'en','vi'){
 $option=$language.DropDownItems.Add(@{en='English';vi='Tiếng Việt'}[$code])
 $option.Tag=$code
 $option.Add_Click({$pref.lang=$this.Tag;translateMenu;savePrefs;render})
}
$mode=$look.DropDownItems.Add('Display')
foreach($t in 'Used','Remaining'){$mode.DropDownItems.Add($t).Add_Click({$pref.mode=$this.Tag;savePrefs;render})}
$blur=$look.DropDownItems.Add("Backdrop blur   $($pref.strength)%")
$blur.Enabled=$false
$slider=New-Object Windows.Forms.TrackBar
$slider.AutoSize=$false
$slider.Size=[Drawing.Size]::new(194,30)
$slider.Maximum=100
$slider.TickStyle='None'
$slider.LargeChange=10
$slider.Value=$pref.strength
$slider.AccessibleName='Backdrop blur'
$sliderHost=[Windows.Forms.ToolStripControlHost]::new($slider)
$sliderHost.AutoSize=$false
$sliderHost.Size=$slider.Size
$look.DropDownItems.Add($sliderHost)|Out-Null
$slider.Add_ValueChanged({
 $pref.strength=$slider.Value
 $blur.Text="$(trLabel 'Backdrop blur')   $($pref.strength)%"
 foreach($view in $views.Values){applyBackdrop $view}
})
$slider.Add_MouseUp({savePrefs})
$slider.Add_KeyUp({savePrefs})
$m.Add_Closed({savePrefs})
$fontTitle=$look.DropDownItems.Add("Font size   $($pref.fontSize)")
$fontTitle.Enabled=$false
$fontSlider=New-Object Windows.Forms.TrackBar
$fontSlider.AutoSize=$false
$fontSlider.Size=$slider.Size
$fontSlider.Maximum=18
$fontSlider.Minimum=9
$fontSlider.TickStyle='None'
$fontSlider.LargeChange=1
$fontSlider.Value=$pref.fontSize
$fontSlider.AccessibleName='HUD font size'
$fontHost=[Windows.Forms.ToolStripControlHost]::new($fontSlider)
$fontHost.AutoSize=$false
$fontHost.Size=$fontSlider.Size
$look.DropDownItems.Add($fontHost)|Out-Null
$fontSlider.Add_ValueChanged({
 $pref.fontSize=$fontSlider.Value
 $fontTitle.Text="$(trLabel 'Font size')   $($pref.fontSize)"
 foreach($view in $views.Values){$view.bars=@{}}
 render
})
$fontSlider.Add_MouseUp({savePrefs})
$fontSlider.Add_KeyUp({savePrefs})
$look.DropDownItems.Add('Reset font size (11)').Add_Click({$fontSlider.Value=11;savePrefs})
$places=$m.Items.Add('Corners')
foreach($c in $corners){
 $places.DropDownItems.Add($c).Add_Click({
  $key=$this.Tag
  if($key -in $pref.positions){
   if($pref.positions.Count -gt 1){$pref.positions=@($pref.positions|Where-Object {$_ -ne $key})}
  }else{$pref.positions+=@($key)}
  savePrefs;render
 })
}
$places.DropDownItems.Add('All four corners').Add_Click({$pref.positions=@($corners);savePrefs;render})
$places.DropDownItems.Add('Bottom right only').Add_Click({$pref.positions=@('Bottom right');savePrefs;render})
$dodge=$settings.DropDownItems.Add('Hide near pointer')
$dodge.Add_Click({$pref.dodge=!$pref.dodge;savePrefs;render})
$m.Items.Add('Refresh').Add_Click({refresh;syncAntigravity})
$times=$m.Items.Add('Reset times')
$info=$times.DropDownItems.Add('Usage')
$toggle=$m.Items.Add('Hide HUD')
$toggle.Add_Click({$state.hidden=!$state.hidden;render})
$m.Items.Add('Exit').Add_Click({[Windows.Threading.Dispatcher]::CurrentDispatcher.InvokeShutdown()})
$localized=@((@($m.Items)+@($settings.DropDownItems)+@($look.DropDownItems)) | Where-Object {$vi.ContainsKey($_.Text)})+@($places.DropDownItems)+@($mode.DropDownItems)
foreach($item in $localized){$item.Tag=$item.Text}
translateMenu
$state.running=@(runningApps)
refresh
syncAntigravity
$watch=New-Object Windows.Threading.DispatcherTimer
$watch.Interval=[TimeSpan]::FromSeconds(3)
$watch.Add_Tick({updateApps})
$watch.Start()
$timer=New-Object Windows.Threading.DispatcherTimer
$timer.Interval=[TimeSpan]::FromMinutes(1)
$timer.Add_Tick({refresh})
$timer.Start()
$hover=New-Object Windows.Threading.DispatcherTimer
$hover.Interval=[TimeSpan]::FromMilliseconds(90)
$hotWindow=$views['Bottom right'].handle
$source=[Windows.Interop.HwndSource]::FromHwnd($hotWindow)
$hook=[Windows.Interop.HwndSourceHook]{
 param($hwnd,$msg,$wp,$lp,$handled)
 if($msg -eq 786 -and $wp.ToInt32() -eq 51){$signal.Set()|Out-Null;$handled.Value=$true}
 return [IntPtr]::Zero
}
$source.AddHook($hook)
$registered=[Overlay]::RegisterHotKey($hotWindow,51,0x4003,0x55)
if($registered){$tray.Text="$title - Ctrl+Alt+U"}
$hover.Add_Tick({visibility;if($signal.WaitOne(0)){openSettings}})
$hover.Start()
$tray.Visible=$true

try{[Windows.Threading.Dispatcher]::Run()}finally{if($registered){[Overlay]::UnregisterHotKey($hotWindow,51)|Out-Null};$signal.Dispose();$tray.Dispose()}
























