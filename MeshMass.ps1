param([string]$Model)
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()
$script:result=$null
$script:proc=$null
$script:tempDir=$null
$form=New-Object Windows.Forms.Form
$form.Text='Mesh Mass'
$form.ClientSize=New-Object Drawing.Size(680,530)
$form.StartPosition='CenterScreen'
$form.MinimumSize=New-Object Drawing.Size(696,569)
$form.Font=New-Object Drawing.Font('Segoe UI',10)
$form.BackColor=[Drawing.Color]::FromArgb(245,247,250)
function Add-Control($type,$x,$y,$w,$h,$text='') {
    $c=New-Object "Windows.Forms.$type"
    $c.SetBounds($x,$y,$w,$h); $c.Text=$text
    $form.Controls.Add($c); return $c
}
$drop=Add-Control Label 16 14 648 76 "Drop a 3D model here"
$drop.TextAlign='MiddleCenter'; $drop.BorderStyle='FixedSingle'; $drop.BackColor=[Drawing.Color]::White
$drop.Font=New-Object Drawing.Font('Segoe UI',16,[Drawing.FontStyle]::Bold)
$drop.AllowDrop=$true; $form.AllowDrop=$true
$open=Add-Control Button 16 100 116 31 'Browse...'
$dark=Add-Control CheckBox 584 100 80 31 'Dark'
$dark.Checked=$true
$file=Add-Control Label 142 105 432 46 ''
$file.AutoEllipsis=$true
$null=Add-Control Label 16 158 160 25 'Input length scale'
$unit=Add-Control ComboBox 16 182 195 29
$unit.DropDownStyle='DropDownList'
$unit.Items.AddRange(@('Use file scale','1 unit = 1 metre','1 unit = 1 centimetre','1 unit = 1 millimetre','1 unit = 1 inch','1 unit = 1 foot'))
$unit.SelectedIndex=0
$null=Add-Control Label 226 158 255 25 'Material preset'
$material=Add-Control ComboBox 226 182 254 29
$material.DropDownStyle='DropDownList'
$presets=[ordered]@{
    'Custom'=1.0; 'Aluminium'=2.70; 'Steel'=7.85; 'Stainless steel'=7.76
    'Cast iron'=7.20; 'Brass'=8.50; 'Copper'=8.96; 'Titanium'=4.50
    'ABS'=1.07; 'PLA'=1.25; 'PETG'=1.27; 'Acrylic'=1.19; 'Nylon'=1.16
    'Polycarbonate'=1.20; 'Polypropylene'=0.90; 'HDPE'=0.95
    'Softwood (typical)'=0.45; 'Hardwood (typical)'=0.70; 'Plywood (typical)'=0.60
    'Glass'=2.50; 'Concrete'=2.40; 'Water'=1.00
}
foreach($key in $presets.Keys){[void]$material.Items.Add($key)}
$material.SelectedIndex=0
$null=Add-Control Label 496 158 170 25 'Density (g/cm3)'
$density=Add-Control NumericUpDown 496 182 168 29
$density.DecimalPlaces=3; $density.Increment=0.01; $density.Minimum=0.001; $density.Maximum=100; $density.Value=1
$volume=Add-Control Label 16 230 648 35 'Volume: --'
$volume.Font=New-Object Drawing.Font('Segoe UI',16,[Drawing.FontStyle]::Bold)
$mass=Add-Control Label 16 270 648 40 'Estimated mass: --'
$mass.Font=New-Object Drawing.Font('Segoe UI',15,[Drawing.FontStyle]::Bold)
$status=Add-Control Label 16 319 648 47 'Choose a model to begin.'
$details=Add-Control TextBox 16 373 648 113
$details.Multiline=$true; $details.ReadOnly=$true; $details.ScrollBars='Vertical'; $details.BackColor=[Drawing.Color]::White
$copy=Add-Control Button 16 493 143 29 'Copy results'
$copy.Enabled=$false
$null=Add-Control Label 170 497 494 28 'Density presets are approximate; use actual material data when known.'
function Apply-Theme {
    $d=$dark.Checked
    $bg=if($d){[Drawing.Color]::FromArgb(29,32,38)}else{[Drawing.Color]::FromArgb(239,242,246)}
    $panel=if($d){[Drawing.Color]::FromArgb(39,43,51)}else{[Drawing.Color]::White}
    $fg=if($d){[Drawing.Color]::FromArgb(213,220,230)}else{[Drawing.Color]::FromArgb(35,44,58)}
    $primary=if($d){[Drawing.Color]::FromArgb(49,76,106)}else{[Drawing.Color]::FromArgb(198,219,240)}
    $hover=if($d){[Drawing.Color]::FromArgb(60,69,82)}else{[Drawing.Color]::FromArgb(210,222,235)}
    $form.BackColor=$bg; $form.ForeColor=$fg
    foreach($c in $form.Controls){
        $c.BackColor=$bg; $c.ForeColor=$fg
        if($c -is [Windows.Forms.Button]){
            $c.FlatStyle='Flat';$c.FlatAppearance.BorderSize=0
            $c.BackColor=if($c -eq $open){$primary}else{$panel}
            $c.FlatAppearance.MouseOverBackColor=$hover
        }elseif($c -is [Windows.Forms.ComboBox]){
            $c.FlatStyle='Flat';$c.BackColor=$panel
        }elseif($c -is [Windows.Forms.TextBoxBase]){
            $c.BorderStyle='None';$c.BackColor=$panel
        }elseif($c -is [Windows.Forms.NumericUpDown]){
            $c.BackColor=$panel
            foreach($child in $c.Controls){$child.BackColor=$panel;$child.ForeColor=$fg}
        }
    }
    $drop.BackColor=$panel;$drop.BorderStyle='None'
}
$dark.Add_CheckedChanged({Apply-Theme})
Apply-Theme
function Format-Value([double]$v) { return $v.ToString('G8',[Globalization.CultureInfo]::InvariantCulture) }
function Refresh-Result {
    if($null -eq $script:result){return}
    $r=$script:result
    $f=switch($unit.SelectedIndex){
        0 { $r.scene_meters_per_unit }
        1 { 1.0 }
        2 { 0.01 }
        3 { 0.001 }
        4 { 0.0254 }
        5 { 0.3048 }
    }
    $bad=@($r.objects | Where-Object {$_.boundary -gt 0 -or $_.nonmanifold -gt 0 -or $_.winding -gt 0 -or $_.faces -eq 0})
    $volume.Text='Volume: '+(Format-Value $r.total)+' unit^3'
    if($null -ne $f){
        $cc=[double]$r.total*[math]::Pow([double]$f*100,3)
        $volume.Text='Volume: '+(Format-Value $cc)+' cm3'
        $g=$cc*[double]$density.Value
        $prefix=if($bad.Count -gt 0){'Provisional mass: '}else{'Estimated mass: '}
        $mass.Text=$prefix+(Format-Value $g)+' g / '+(Format-Value ($g/1000))+' kg'
    }else{$mass.Text='Select input length scale for mass'}
    $issues=if($bad.Count -gt 0){'WARNING: '+$bad.Count+' mesh(es) have open or inconsistent geometry; result is approximate.'}else{'Topology check passed.'}
    $status.Text=$issues+'  Overlaps and self-intersections are not checked.'
    $details.Text=($r.objects | ForEach-Object {
        '{0}: {1} unit^3 | {2} faces | {3} open edges | {4} other nonmanifold | {5} winding issues' -f $_.name,(Format-Value $_.volume),$_.faces,$_.boundary,$_.nonmanifold,$_.winding
    }) -join [Environment]::NewLine
    $copy.Enabled=$true
}
function Clear-Temp {
    if($script:tempDir -and (Test-Path -LiteralPath $script:tempDir)){
        Get-ChildItem -LiteralPath $script:tempDir -File | Remove-Item -Force
        Remove-Item -LiteralPath $script:tempDir -Force
    }
    $script:tempDir=$null
}
$timer=New-Object Windows.Forms.Timer
$timer.Interval=250
$timer.Add_Tick({
    if($null -eq $script:proc -or -not $script:proc.HasExited){return}
    $timer.Stop()
    try{
        $out=Join-Path $script:tempDir 'result.json'
        if(-not (Test-Path -LiteralPath $out)){throw ('Measurement engine did not return a result. '+(Get-Content (Join-Path $script:tempDir 'stderr.txt') -Raw -ErrorAction SilentlyContinue))}
        $r=Get-Content -LiteralPath $out -Raw | ConvertFrom-Json
        if($r.error){throw $r.error}
        $script:result=$r
        if($null -eq $r.scene_meters_per_unit){$unit.SelectedIndex=0}
        else{$unit.SelectedIndex=0}
        Refresh-Result
    }catch{
        $status.Text='Measurement failed.'
        $details.Text=$_.Exception.Message
    }finally{
        $script:proc.Dispose()
        $script:proc=$null
        Clear-Temp
        $open.Enabled=$true
    }
})
function Load-Model([string]$path) {
    if($script:proc){return}
    if(-not (Test-Path -LiteralPath $path -PathType Leaf)){return}
    $path=(Get-Item -LiteralPath $path).FullName
    if([IO.Path]::GetExtension($path).ToLowerInvariant() -notin @('.blend','.obj','.stl','.ply','.fbx','.glb','.gltf','.step','.stp')){
        $status.Text='Unsupported format. Use BLEND, OBJ, STL, PLY, FBX, GLB, GLTF, STEP or STP.';return
    }
    $script:result=$null; $copy.Enabled=$false
    $file.Text=$path; $volume.Text='Volume: --';$mass.Text='Estimated mass: --'
    $status.Text='Measuring in Blender...';$details.Clear();$open.Enabled=$false
    try{
        if([IO.Path]::GetExtension($path).ToLowerInvariant() -in @('.step','.stp')){
            $status.Text='Measuring CAD solids...'
            $python=$env:MESH_MASS_CAD_PYTHON
            if(-not $python){$python=Join-Path $PSScriptRoot '.venv\Scripts\python.exe'}
            if(-not (Test-Path -LiteralPath $python)){throw 'STEP requires CadQuery. See README for setup.'}
            $script:tempDir=Join-Path ([IO.Path]::GetTempPath()) ('MeshMass-'+[guid]::NewGuid().ToString('N'))
            New-Item -Path $script:tempDir -ItemType Directory | Out-Null
            $arg='"'+(Join-Path $PSScriptRoot 'measure_step.py')+'" "'+$path+'" "'+(Join-Path $script:tempDir 'result.json')+'"'
            $script:proc=Start-Process -FilePath $python -ArgumentList $arg -PassThru -WindowStyle Hidden -RedirectStandardError (Join-Path $script:tempDir 'stderr.txt')
        }else{
        $blender=(Get-Command blender.exe -ErrorAction SilentlyContinue).Source
        if(-not $blender){
            $blender=Get-ChildItem 'C:\Program Files\Blender Foundation' -Filter blender.exe -Recurse -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1 -ExpandProperty FullName
        }
        if(-not $blender){throw 'Blender was not found. Install Blender 4.2 or later.'}
        $script:tempDir=Join-Path ([IO.Path]::GetTempPath()) ('MeshMass-'+[guid]::NewGuid().ToString('N'))
        New-Item -Path $script:tempDir -ItemType Directory | Out-Null
        $py=Join-Path $PSScriptRoot 'measure.py'
        $out=Join-Path $script:tempDir 'result.json'
        $arg='--background --factory-startup --disable-autoexec --python "'+$py+'" -- "'+$path+'" "'+$out+'"'
        $script:proc=Start-Process -FilePath $blender -ArgumentList $arg -PassThru -WindowStyle Hidden -RedirectStandardOutput (Join-Path $script:tempDir 'stdout.txt') -RedirectStandardError (Join-Path $script:tempDir 'stderr.txt')
        }
        $timer.Start()
    }catch{$status.Text='Measurement failed.';$details.Text=$_.Exception.Message;$open.Enabled=$true;Clear-Temp}
}
$open.Add_Click({
    $dialog=New-Object Windows.Forms.OpenFileDialog
    $dialog.Filter='3D models|*.blend;*.obj;*.stl;*.ply;*.fbx;*.glb;*.gltf;*.step;*.stp|All files|*.*'
    if($dialog.ShowDialog() -eq 'OK'){Load-Model $dialog.FileName}
    $dialog.Dispose()
})
foreach($target in @($form,$drop)){
    $target.Add_DragEnter({param($sender,$e) if($e.Data.GetDataPresent([Windows.Forms.DataFormats]::FileDrop)){$e.Effect='Copy'}})
    $target.Add_DragDrop({param($sender,$e) $paths=$e.Data.GetData([Windows.Forms.DataFormats]::FileDrop);if($paths.Count -gt 0){Load-Model $paths[0]}})
}
$material.Add_SelectedIndexChanged({$density.Value=[decimal]$presets[$material.SelectedItem];Refresh-Result})
$density.Add_ValueChanged({Refresh-Result})
$unit.Add_SelectedIndexChanged({Refresh-Result})
$copy.Add_Click({[Windows.Forms.Clipboard]::SetText(($file.Text,$volume.Text,$mass.Text,('Material: '+$material.SelectedItem+' ('+$density.Value+' g/cm3)'),$status.Text,$details.Text) -join [Environment]::NewLine)})
$form.Add_FormClosing({$timer.Stop(); if($script:proc -and -not $script:proc.HasExited){$script:proc.Kill();$script:proc.WaitForExit()};Clear-Temp})
if($Model){$form.Add_Shown({Load-Model $Model})}
[void]$form.ShowDialog()




