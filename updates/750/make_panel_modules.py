from __future__ import annotations

import subprocess
import struct
import zlib
from pathlib import Path


WORKSPACE = Path(__file__).resolve().parents[3]
ROOT = WORKSPACE / "analysis" / "robloxexec_build" / "port750_probe"
COMPILER = ROOT.parent.parent / "luau_750" / "build_host" / "luau-compile.exe"
OUTPUT = ROOT / "panel_750.h"
GENERATED = ROOT / "panel_generated"
BUNDLE = Path(__file__).with_name("panel.bundle")
LIMIT = 279
statements: list[str] = []


def add(statement: str) -> None:
    statements.append(statement)


add("if not _G then _G={} end; _G.RE750={}")
for statement in (
    "P.gold=Color3.fromRGB(196,151,62)",
    "P.white=Color3.fromRGB(240,232,218)",
    "P.bg=Color3.fromRGB(27,28,30)",
    "P.surface=Color3.fromRGB(44,45,47)",
    "P.control=Color3.fromRGB(64,57,45)",
    'P.make=function(class,parent) local o=Instance.new(class); o.Parent=parent; return o end',
    'P.button=function(parent,text) local b=P.make("TextButton",parent); b.Text=text; return b end',
    'P.label=function(parent,text) local b=P.make("TextLabel",parent); b.Text=text; b.BackgroundTransparency=1; return b end',
    'P.corner=function(o) local c=P.make("UICorner",o); c.CornerRadius=UDim.new(0,12) end',
    "P.styleText=function(b) b.Font=Enum.Font.GothamBold; b.TextColor3=P.white; b.TextSize=18 end",
    "P.styleButton=function(b) b.BackgroundColor3=P.control; P.styleText(b); P.corner(b) end",
    "P.styleRow=function(b) b.BackgroundColor3=P.surface; P.corner(b) end",
    "P.rect=function(b,x,y,w,h) b.Position=UDim2.fromOffset(x,y); b.Size=UDim2.fromOffset(w,h) end",
    'P.old=game.Players.LocalPlayer.PlayerGui:FindFirstChild("RobloxExec750Panel")',
    "if P.old then P.old:Destroy() end",
    'P.gui=P.make("ScreenGui",game.Players.LocalPlayer.PlayerGui)',
    'P.gui.Name="RobloxExec750Panel"',
    "P.gui.ResetOnSpawn=false",
    "P.gui.IgnoreGuiInset=true",
    "P.gui.DisplayOrder=1000000",
    'P.star=P.button(P.gui,"★")',
    "P.star.Visible=false",
    "P.star.Size=UDim2.fromOffset(80,80)",
    "P.star.Position=UDim2.new(.5,-40,0,20)",
    "P.star.BackgroundTransparency=1",
    "P.star.TextColor3=P.gold",
    "P.star.TextStrokeColor3=Color3.fromRGB(36,25,9)",
    "P.star.TextStrokeTransparency=.1",
    "P.star.TextSize=64",
    "P.star.ZIndex=210",
    "P.star.Active=true",
    "P.star.Modal=true",
    'P.panel=P.make("Frame",P.gui)',
    'P.panel.Name="Panel"',
    "P.panel.AnchorPoint=Vector2.new(.5,.5)",
    "P.panel.Position=UDim2.fromScale(.5,.5)",
    "P.panel.Size=UDim2.fromOffset(500,462)",
    "P.panel.BackgroundColor3=P.bg",
    "P.panel.Visible=false",
    "P.panel.ZIndex=201",
    "P.corner(P.panel)",
    'P.outline=P.make("UIStroke",P.panel)',
    "P.outline.Color=P.gold",
    "P.outline.Thickness=2",
    'P.personTab=P.button(P.panel,"👤 POSTAĆ")',
    "P.rect(P.personTab,12,8,200,44)",
    "P.styleButton(P.personTab)",
    "P.personTab.ZIndex=202",
    'P.buildTab=P.button(P.panel,"🧱 BUDUJ")',
    "P.rect(P.buildTab,290,8,140,44)",
    "P.styleButton(P.buildTab)",
    "P.buildTab.ZIndex=202",
    'P.headerStar=P.button(P.panel,"★")',
    'P.rect(P.headerStar,218,3,68,52)',
    'P.headerStar.BackgroundTransparency=1',
    'P.headerStar.TextColor3=P.gold',
    'P.headerStar.TextSize=40',
    'P.headerStar.ZIndex=203',
    'P.close=P.button(P.panel,"×")',
    "P.rect(P.close,444,8,42,42)",
    "P.styleButton(P.close)",
    "P.close.ZIndex=202",
    'P.closePanel=function() P.panel.Visible=false; P.star.Visible=true; P.hint.Visible=P.buildKind~=nil end',
    "P.close.Activated:Connect(P.closePanel)",
):
    add(statement)


def row(key: str, label: str, y: int, numeric: bool = False) -> None:
    add(f'P.{key}row=P.make("Frame",P.panel)')
    add(f"P.rect(P.{key}row,12,{y},476,60)")
    add(f"P.styleRow(P.{key}row)")
    add(f"P.{key}row.ZIndex=202")
    add(f'P.{key}label=P.label(P.{key}row,"{label}")')
    add(f"P.rect(P.{key}label,12,4,300,52)")
    add(f"P.styleText(P.{key}label)")
    add(f"P.{key}label.TextXAlignment=Enum.TextXAlignment.Left")
    add(f"P.{key}label.ZIndex=203")
    if numeric:
        for suffix, text, x, width in (("minus", "−", 318, 44), ("plus", "+", 420, 44)):
            add(f'P.{key}{suffix}=P.button(P.{key}row,"{text}")')
            add(f"P.rect(P.{key}{suffix},{x},7,{width},46)")
            add(f"P.styleButton(P.{key}{suffix})")
            add(f"P.{key}{suffix}.ZIndex=203")
        add(f'P.{key}val=P.label(P.{key}row,"—")')
        add(f"P.rect(P.{key}val,364,7,54,46)")
        add(f"P.styleText(P.{key}val)")
        add(f"P.{key}val.ZIndex=203")
    else:
        add(f'P.{key}btn=P.button(P.{key}row,"WYŁ.")')
        add(f"P.rect(P.{key}btn,374,7,90,46)")
        add(f"P.styleButton(P.{key}btn)")
        add(f"P.{key}btn.ZIndex=203")


row("s", "⚡  PRĘDKOŚĆ", 60, True)
row("j", "↑  MOC SKOKU", 128, True)
row("i", "↑↑  INFINITE JUMP", 196)
row("f", "✈  SUPERMAN", 264)
row("n", "🚪  NOCLIP", 332)

for statement in (
    'P.status=P.label(P.panel,"Gotowe")',
    "P.rect(P.status,18,405,240,40)",
    "P.styleText(P.status)",
    "P.status.TextSize=14",
    "P.status.TextXAlignment=Enum.TextXAlignment.Left",
    "P.status.ZIndex=202",
    'P.resetBtn=P.button(P.panel,"🔄  PRZYWRÓĆ")',
    "P.rect(P.resetBtn,295,400,193,45)",
    "P.styleButton(P.resetBtn)",
    "P.resetBtn.ZIndex=202",
    'P.personUi={P.srow,P.jrow,P.irow,P.frow,P.nrow,P.status,P.resetBtn}',
    'P.buildUi={}',
    'P.addBuildUi=function(v) table.insert(P.buildUi,v) end',
    'P.setVisible=function(items,on) for _,v in items do v.Visible=on end end',
    'P.page="person"',
    'P.tabColors=function() P.personTab.BackgroundColor3=P.page=="person" and P.gold or P.control end',
    'P.tabText=function() P.personTab.TextColor3=P.page=="person" and P.bg or P.white end',
    'P.buildTabColors=function() P.buildTab.BackgroundColor3=P.page=="build" and P.gold or P.control end',
    'P.buildTabText=function() P.buildTab.TextColor3=P.page=="build" and P.bg or P.white end',
    'P.showPerson=function() P.setVisible(P.personUi,P.page=="person") end',
    'P.showBuilder=function() P.setVisible(P.buildUi,P.page=="build") end',
    'P.showPage=function(name) P.page=name; P.showPerson(); P.showBuilder() end',
    'P.refreshTabs=function() P.tabColors(); P.tabText(); P.buildTabColors(); P.buildTabText() end',
    'P.selectPage=function(name) if name=="person" and P.endBuild then P.endBuild() end; P.showPage(name); P.refreshTabs() end',
    'P.personTab.Activated:Connect(function() P.selectPage("person") end)',
    'P.buildTab.Activated:Connect(function() P.selectPage("build") end)',
    'P.h=function() local c=game.Players.LocalPlayer.Character; return c and c:FindFirstChildOfClass("Humanoid") end',
    'P.captureDefault=function(h) P.defaultHum=h; P.defaultSpeed=h.WalkSpeed; P.captureJump(h) end',
    'P.captureJump=function(h) P.defaultJump=h.JumpPower; P.defaultUseJumpPower=h.UseJumpPower end',
    'P.ensureDefaults=function() local h=P.h(); if h and h~=P.defaultHum then P.captureDefault(h) end end',
    'P.ensureDefaults()',
    'P.speed=function(d) local h=P.h(); if h then h.WalkSpeed=math.clamp(h.WalkSpeed+d,0,150) end end',
    'P.speedVal=function() local h=P.h(); P.sval.Text=h and tostring(math.floor(h.WalkSpeed)) or "?" end',
    'P.jump=function(d) local h=P.h(); if h then h.UseJumpPower=true; h.JumpPower=math.clamp(h.JumpPower+d,0,250) end end',
    'P.jumpVal=function() local h=P.h(); P.jval.Text=h and tostring(math.floor(h.JumpPower)) or "?" end',
    "P.speedVal()",
    "P.jumpVal()",
    'P.changeSpeed=function(d) P.ensureDefaults(); P.speed(d); P.speedVal() end',
    'P.changeJump=function(d) P.ensureDefaults(); P.jump(d); P.jumpVal() end',
    "P.sminus.Activated:Connect(function() P.changeSpeed(-4) end)",
    "P.splus.Activated:Connect(function() P.changeSpeed(4) end)",
    "P.jminus.Activated:Connect(function() P.changeJump(-10) end)",
    "P.jplus.Activated:Connect(function() P.changeJump(10) end)",
    "P.infOn=false",
    'P.toggleInf=function() P.infOn=not P.infOn; P.ibtn.Text=P.infOn and "WŁ." or "WYŁ." end',
    "P.doJump=function() local h=P.h(); if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end",
    "P.onJump=function() if P.infOn then P.doJump() end end",
    "P.ibtn.Activated:Connect(P.toggleInf)",
    'game:GetService("UserInputService").JumpRequest:Connect(P.onJump)',
    "P.validBegin=function(i) return i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 end",
    "P.startDrag=function(i) P.drag=i; P.start=i.Position; P.o=P.star.Position; P.moved=false end",
    "P.begin=function(i) if P.validBegin(i) then P.startDrag(i) end end",
    "P.isMouseDrag=function() return P.drag and P.drag.UserInputType==Enum.UserInputType.MouseButton1 end",
    "P.isMouseMove=function(i) return i.UserInputType==Enum.UserInputType.MouseMovement end",
    "P.movingInput=function(i) return i==P.drag or (P.isMouseDrag() and P.isMouseMove(i)) end",
    "P.move=function(i) if P.movingInput(i) then P.q=i.Position-P.start; P.update() end end",
    "P.update=function() if P.q.Magnitude>15 then P.moved=true end; if P.moved then P.place() end end",
    "P.place=function() P.star.Position=P.o+UDim2.fromOffset(P.q.X,P.q.Y) end",
    "P.refreshValues=function() P.ensureDefaults(); P.speedVal(); P.jumpVal() end",
    'P.syncHint=function() P.hint.Visible=not P.panel.Visible and P.buildKind~=nil end',
    'P.syncStar=function() P.star.Visible=not P.panel.Visible end',
    'P.toggleVisibility=function() P.panel.Visible=not P.panel.Visible; P.syncStar(); P.syncHint() end',
    "P.togglePanel=function() P.refreshValues(); P.toggleVisibility() end",
    'P.headerStar.Activated:Connect(P.togglePanel)',
    'P.openLater=function() task.delay(.12,P.togglePanel) end',
    "P.finish=function(i) if i~=P.drag then return end; P.drag=nil; if not P.moved then P.openLater() end end",
    "P.star.InputBegan:Connect(P.begin)",
    'game:GetService("UserInputService").InputChanged:Connect(P.move)',
    'game:GetService("UserInputService").InputEnded:Connect(P.finish)',
):
    add(statement)

# Flight physics and the shoulder pose are split into small functions because
# the 2.750 client rejects larger externally loaded bytecode chunks.
for statement in (
    "P.flyOn=false",
    "P.up=false",
    "P.down=false",
    'P.flightControls=P.make("Frame",P.gui)',
    "P.flightControls.BackgroundTransparency=1",
    "P.flightControls.Size=UDim2.fromOffset(180,130)",
    "P.flightControls.Position=UDim2.new(0,18,1,-160)",
    "P.flightControls.Visible=false",
    "P.flightControls.ZIndex=205",
    'P.upBtn=P.button(P.flightControls,"▲ GÓRA")',
    "P.rect(P.upBtn,0,0,160,52)",
    "P.styleButton(P.upBtn)",
    "P.upBtn.ZIndex=206",
    'P.downBtn=P.button(P.flightControls,"▼ DÓŁ")',
    "P.rect(P.downBtn,0,62,160,52)",
    "P.styleButton(P.downBtn)",
    "P.downBtn.ZIndex=206",
    'P.upBtn.InputBegan:Connect(function() P.up=true end)',
    'P.upBtn.InputEnded:Connect(function() P.up=false end)',
    'P.downBtn.InputBegan:Connect(function() P.down=true end)',
    'P.downBtn.InputEnded:Connect(function() P.down=false end)',
    'P.findChar=function() P.char=game.Players.LocalPlayer.Character; P.hum=P.h() end',
    'P.findRoot=function() P.root=P.char and P.char:FindFirstChild("HumanoidRootPart") end',
    'P.configV=function() P.v.MaxForce=Vector3.new(1e6,1e6,1e6); P.v.P=18000 end',
    'P.configG=function() P.g.MaxTorque=Vector3.new(1e6,1e6,1e6); P.configG2() end',
    'P.configG2=function() P.g.P=12000; P.g.D=500 end',
    'P.createV=function() P.v=P.make("BodyVelocity",P.root); P.configV() end',
    'P.createG=function() P.g=P.make("BodyGyro",P.root); P.configG() end',
    'P.createBodies=function() P.createV(); P.createG() end',
    'P.armFind=function(a,b) return P.char:FindFirstChild(a,true) or P.char:FindFirstChild(b,true) end',
    'P.findRight=function() P.rs=P.armFind("RightShoulder","Right Shoulder") end',
    'P.findLeft=function() P.ls=P.armFind("LeftShoulder","Left Shoulder") end',
    'P.findArms=function() P.findRight(); P.findLeft() end',
    'P.findNeck=function() P.neck=P.char:FindFirstChild("Neck",true) end',
    'P.poseRight=function() if P.rs then P.rs.Transform=CFrame.Angles(0,0,2.8) end end',
    'P.poseLeft=function() if P.ls then P.ls.Transform=CFrame.Angles(0,0,-2.8) end end',
    'P.poseNeck=function() if P.neck then P.neck.Transform=CFrame.Angles(.4,0,0) end end',
    'P.pose=function() P.poseRight(); P.poseLeft(); P.poseNeck() end',
    'P.resetArm=function(m) if m then m.Transform=CFrame.new() end end',
    'P.resetPose=function() P.resetArm(P.rs); P.resetArm(P.ls); P.resetArm(P.neck) end',
    'P.vertical=function() return (P.up and 1 or 0)-(P.down and 1 or 0) end',
    'P.motion=function() local d=P.d; return d.Magnitude>0 and d.Unit*60 or Vector3.new() end',
    'P.applyVelocity=function() P.v.Velocity=P.motion() end',
    'P.setVertical=function() P.vy=P.vertical() end',
    'P.setDirection=function() P.d=P.hum.MoveDirection+Vector3.new(0,P.vy,0) end',
    'P.updateVelocity=function() P.setVertical(); P.setDirection(); P.applyVelocity() end',
    'P.cameraLook=function() P.camdir=workspace.CurrentCamera.CFrame.LookVector end',
    'P.heading=function() local d=P.camdir; P.hdir=Vector3.new(d.X,0,d.Z) end',
    'P.face=function() P.t=CFrame.lookAt(P.root.Position,P.root.Position+P.hdir) end',
    'P.applyGyro=function() P.g.CFrame=P.t*CFrame.Angles(-math.pi/2,0,0) end',
    'P.updateGyro=function() P.cameraLook(); P.heading(); P.face(); P.applyGyro() end',
    'P.step=function() if not P.flyOn then return end; P.updateVelocity(); P.updateGyro(); P.pose() end',
    'P.connectFly=function() P.flyConn=game:GetService("RunService").PreSimulation:Connect(P.step) end',
    'P.startFly2=function() P.flyOn=true; P.hum.PlatformStand=true; P.hum.AutoRotate=false; P.startFly3() end',
    'P.startFly3=function() P.createBodies(); P.findArms(); P.findNeck(); P.connectFly() end',
    'P.startFly=function() P.findChar(); P.findRoot(); if P.root and P.hum then P.startFly2() end end',
    'P.restoreHum=function() if P.hum and P.hum.Parent then P.hum.PlatformStand=false; P.hum.AutoRotate=true end end',
    'P.cleanupBodies=function() if P.v then P.v:Destroy() end; if P.g then P.g:Destroy() end end',
    'P.cleanupFly=function() P.cleanupBodies(); P.resetPose(); P.restoreHum() end',
    'P.stopFly=function() P.flyOn=false; if P.flyConn then P.flyConn:Disconnect() end; P.cleanupFly() end',
    'P.flyUI=function() P.fbtn.Text=P.flyOn and "WŁ." or "WYŁ."; P.flightControls.Visible=P.flyOn end',
    'P.toggleFly=function() if P.flyOn then P.stopFly() else P.startFly() end; P.flyUI() end',
    'P.fbtn.Activated:Connect(P.toggleFly)',
    'P.noclipOn=false',
    'P.nparts={}',
    'P.saveCollision=function(v) if P.nparts[v]==nil then P.nparts[v]=v.CanCollide end end',
    'P.noclipPart=function(v) if v:IsA("BasePart") then P.saveCollision(v); v.CanCollide=false end end',
    'P.scanNoclip=function(c) for _,v in c:GetDescendants() do P.noclipPart(v) end end',
    'P.noclipStep=function() local c=game.Players.LocalPlayer.Character; if c then P.scanNoclip(c) end end',
    'P.run=game:GetService("RunService")',
    'P.connectNoclip=function() P.nConn=P.run.PreSimulation:Connect(P.noclipStep) end',
    'P.startNoclip=function() P.noclipOn=true; P.nparts={}; P.connectNoclip(); P.noclipStep() end',
    'P.restoreCollision=function() for v,old in pairs(P.nparts) do if v.Parent then v.CanCollide=old end end end',
    'P.stopNoclip=function() P.noclipOn=false; if P.nConn then P.nConn:Disconnect() end; P.restoreCollision() end',
    'P.noclipUI=function() P.nbtn.Text=P.noclipOn and "WŁ." or "WYŁ." end',
    'P.toggleNoclip=function() if P.noclipOn then P.stopNoclip() else P.startNoclip() end; P.noclipUI() end',
    'P.nbtn.Activated:Connect(P.toggleNoclip)',
    'P.resetFlight=function() if P.flyOn then P.stopFly(); P.flyUI() end end',
    'P.resetNoclip=function() if P.noclipOn then P.stopNoclip(); P.noclipUI() end end',
    'P.resetJumpToggle=function() P.infOn=false; P.ibtn.Text="WYŁ." end',
    'P.resetModes=function() P.resetFlight(); P.resetNoclip(); P.resetJumpToggle() end',
    'P.restoreSpeed=function(h) h.WalkSpeed=P.defaultSpeed end',
    'P.restoreJump=function(h) h.JumpPower=P.defaultJump; h.UseJumpPower=P.defaultUseJumpPower end',
    'P.restoreStats=function() P.ensureDefaults(); local h=P.h(); if h then P.restoreSpeed(h); P.restoreJump(h) end end',
    'P.refreshStats=function() P.speedVal(); P.jumpVal(); P.status.Text="Przywrócono" end',
    'P.reset=function() P.resetModes(); P.restoreStats(); P.refreshStats() end',
    'P.resetBtn.Activated:Connect(P.reset)',
    'P.onCharacterAdded=function() P.resetFlight(); P.resetNoclip(); P.defaultHum=nil end',
    'game.Players.LocalPlayer.CharacterAdded:Connect(P.onCharacterAdded)',
):
    add(statement)


# The build tab creates anchored parts only in the local client workspace.
def build_choice(key: str, title: str, y: int, kind: str) -> None:
    add(f'P.{key}=P.button(P.panel,"{title}")')
    add(f"P.rect(P.{key},12,{y},476,60)")
    add(f"P.styleButton(P.{key})")
    add(f"P.{key}.BackgroundColor3=P.surface")
    add(f"P.{key}.ZIndex=202")
    add(f"P.addBuildUi(P.{key})")
    add(f'P.{key}.Activated:Connect(function() P.startBuild("{kind}") end)')


build_choice("blockBtn", "📦  KLOCEK  4 × 4", 60, "block")
build_choice("wallBtn", "🧱  MUR  8 × 6", 128, "wall")
build_choice("fenceBtn", "🚧  PŁOT  8 × 4", 196, "fence")
build_choice("platformBtn", "🟨  PLATFORMA  8 × 8", 264, "platform")

for statement in (
    'P.rotateBtn=P.button(P.panel,"🔄  OBRÓĆ")',
    'P.rect(P.rotateBtn,12,335,150,55)',
    'P.styleButton(P.rotateBtn)',
    'P.rotateBtn.ZIndex=202',
    'P.addBuildUi(P.rotateBtn)',
    'P.undoBtn=P.button(P.panel,"↩️  COFNIJ")',
    'P.rect(P.undoBtn,175,335,150,55)',
    'P.styleButton(P.undoBtn)',
    'P.undoBtn.ZIndex=202',
    'P.addBuildUi(P.undoBtn)',
    'P.clearBtn=P.button(P.panel,"🗑️  WYCZYŚĆ")',
    'P.rect(P.clearBtn,338,335,150,55)',
    'P.styleButton(P.clearBtn)',
    'P.clearBtn.ZIndex=202',
    'P.addBuildUi(P.clearBtn)',
    'P.buildStatus=P.label(P.panel,"LOKALNIE • Wybierz element")',
    'P.rect(P.buildStatus,18,402,330,42)',
    'P.styleText(P.buildStatus)',
    'P.buildStatus.TextSize=14',
    'P.buildStatus.TextXAlignment=Enum.TextXAlignment.Left',
    'P.buildStatus.ZIndex=202',
    'P.addBuildUi(P.buildStatus)',
    'P.stopBtn=P.button(P.panel,"×  KONIEC")',
    'P.rect(P.stopBtn,360,400,128,45)',
    'P.styleButton(P.stopBtn)',
    'P.stopBtn.TextSize=15',
    'P.stopBtn.ZIndex=202',
    'P.addBuildUi(P.stopBtn)',
    'P.hint=P.make("Frame",P.gui)',
    'P.hint.AnchorPoint=Vector2.new(.5,0)',
    'P.hint.Position=UDim2.new(.5,0,0,105)',
    'P.hint.Size=UDim2.fromOffset(390,48)',
    'P.hint.BackgroundColor3=P.bg',
    'P.hint.Visible=false',
    'P.hint.ZIndex=207',
    'P.corner(P.hint)',
    'P.hintText=P.label(P.hint,"Dotknij podłoża")',
    'P.rect(P.hintText,12,0,320,48)',
    'P.styleText(P.hintText)',
    'P.hintText.TextSize=15',
    'P.hintText.TextXAlignment=Enum.TextXAlignment.Left',
    'P.hintText.ZIndex=208',
    'P.hintStop=P.button(P.hint,"×")',
    'P.rect(P.hintStop,338,4,44,40)',
    'P.styleButton(P.hintStop)',
    'P.hintStop.ZIndex=208',
    'P.placed={}',
    'P.buildKind=nil',
    'P.buildRotation=0',
    'P.builderButtons={block=P.blockBtn,wall=P.wallBtn,fence=P.fenceBtn,platform=P.platformBtn}',
    'P.heights={block=4,wall=6,fence=4,platform=.6}',
    'P.names={block="Klocek",wall="Mur",fence="Płot",platform="Platforma"}',
    'P.oldBuild=workspace:FindFirstChild("RobloxExecLocalBuild")',
    'if P.oldBuild then P.oldBuild:Destroy() end',
    'P.buildFolder=P.make("Folder",workspace)',
    'P.buildFolder.Name="RobloxExecLocalBuild"',
    'P.buildMessage=function(t) P.buildStatus.Text="LOKALNIE • "..t end',
    'P.paintChoice=function(k,b) b.BackgroundColor3=k==P.buildKind and P.gold or P.surface end',
    'P.paintChoiceText=function(k,b) b.TextColor3=k==P.buildKind and P.bg or P.white end',
    'P.paintButton=function(k,b) P.paintChoice(k,b); P.paintChoiceText(k,b) end',
    'P.paintBuild=function() for k,b in pairs(P.builderButtons) do P.paintButton(k,b) end end',
    'P.endBuildUi=function() P.hint.Visible=false; P.buildMessage("Tryb zakończony"); P.paintBuild() end',
    'P.endBuild=function() P.buildKind=nil; P.endBuildUi() end',
    'P.showBuildHint=function() P.panel.Visible=false; P.star.Visible=true; P.hint.Visible=true end',
    'P.startMessage=function() P.buildMessage(P.names[P.buildKind].." wybrany") end',
    'P.startBuildUi=function() P.showBuildHint(); P.updateBuildHint(); P.paintBuild(); P.startMessage() end',
    'P.startBuild=function(kind) P.buildKind=kind; P.startBuildUi() end',
    'P.updateBuildHint=function() P.hintText.Text=P.names[P.buildKind].." • dotknij podłoża" end',
    'P.rotateBuild=function() P.buildRotation=(P.buildRotation+90)%360; P.buildMessage("Obrót "..P.buildRotation.."°") end',
    'P.undoBuild=function() local v=table.remove(P.placed); if v then v:Destroy() end; P.buildMessage("Cofnięto element") end',
    'P.clearBuild=function() for _,v in P.placed do v:Destroy() end; P.placed={}; P.buildMessage("Wyczyszczono") end',
    'P.stopBtn.Activated:Connect(P.endBuild)',
    'P.hintStop.Activated:Connect(P.endBuild)',
    'P.rotateBtn.Activated:Connect(P.rotateBuild)',
    'P.undoBtn.Activated:Connect(P.undoBuild)',
    'P.clearBtn.Activated:Connect(P.clearBuild)',
    'P.pieceA=function(p,s,o) p.Size=s; p.CFrame=P.currentBase*CFrame.new(o); p.Anchored=true end',
    'P.pieceB=function(p,c,m) p.Color=c; p.Material=m; p.CanCollide=true end',
    'P.piece=function(s,o,c,m) local p=P.make("Part",P.currentModel); P.pieceA(p,s,o); P.pieceB(p,c,m) end',
    'P.pl=Enum.Material.SmoothPlastic',
    'P.co=Enum.Material.Concrete',
    'P.me=Enum.Material.Metal',
    'P.bcol=P.surface',
    'P.wallSize=Vector3.new(8,6,1)',
    'P.platformSize=Vector3.new(8,.6,8)',
    'P.postSize=Vector3.new(.45,4,.45)',
    'P.railSize=Vector3.new(8,.35,.35)',
    'P.block=function() P.piece(Vector3.new(4,4,4),Vector3.zero,P.gold,P.pl) end',
    'P.wall=function() P.piece(P.wallSize,Vector3.zero,P.bcol,P.co) end',
    'P.platform=function() P.piece(P.platformSize,Vector3.zero,P.control,P.me) end',
    'P.fencePost=function(x) P.piece(P.postSize,Vector3.new(x,0,0),P.gold,P.me) end',
    'P.fenceRail=function(y) P.piece(P.railSize,Vector3.new(0,y,0),P.gold,P.me) end',
    'P.fencePosts=function() P.fencePost(-3.8); P.fencePost(3.8) end',
    'P.fenceRails=function() P.fenceRail(-.8); P.fenceRail(1) end',
    'P.fence=function() P.fencePosts(); P.fenceRails() end',
    'P.buildShape=function() P[P.buildKind]() end',
    'P.makeAt=function(cf) P.currentModel=P.make("Model",P.buildFolder); P.currentBase=cf; P.buildShape() end',
    'P.saveBuild=function() table.insert(P.placed,P.currentModel); P.currentModel=nil end',
    'P.buildPoint=function(hit) return hit.Position+Vector3.new(0,P.heights[P.buildKind]/2,0) end',
    'P.rotFrame=function() return CFrame.Angles(0,math.rad(P.buildRotation),0) end',
    'P.buildFrame=function(hit) return CFrame.new(P.buildPoint(hit))*P.rotFrame() end',
    'P.castParams=function() local v=RaycastParams.new(); v.FilterType=Enum.RaycastFilterType.Exclude; v.IgnoreWater=true; return v end',
    'P.cast=function(pos) local ray=workspace.CurrentCamera:ViewportPointToRay(pos.X,pos.Y); return P.castRay(ray) end',
    'P.castRay=function(ray) local p=P.castParams(); P.filterChar(p); return P.doRay(ray,p) end',
    'P.doRay=function(ray,p) return workspace:Raycast(ray.Origin,ray.Direction*250,p) end',
    'P.filterChar=function(p) local c=game.Players.LocalPlayer.Character; p.FilterDescendantsInstances=c and {c} or {} end',
    'P.placeAt=function(pos) if #P.placed>=120 then P.buildMessage("Limit 120 elementów"); return end; P.placeRay(pos) end',
    'P.placeRay=function(pos) local hit=P.cast(pos); if not hit then P.buildMessage("Brak powierzchni"); return end; P.placeHit(hit) end',
    'P.placeHit=function(hit) if hit.Normal.Y<.65 then P.buildMessage("Wybierz podłoże"); return end; P.placeOnGround(hit) end',
    'P.placedMessage=function() P.buildMessage(P.names[P.buildKind].." ustawiony") end',
    'P.placeOnGround=function(hit) P.makeAt(P.buildFrame(hit)); P.saveBuild(); P.placedMessage() end',
    'P.inX=function(g,p) return p.X>=g.AbsolutePosition.X and p.X<=g.AbsolutePosition.X+g.AbsoluteSize.X end',
    'P.inY=function(g,p) return p.Y>=g.AbsolutePosition.Y and p.Y<=g.AbsolutePosition.Y+g.AbsoluteSize.Y end',
    'P.inGui=function(g,p) return P.inX(g,p) and P.inY(g,p) end',
    'P.hitsFloating=function(p) return P.inGui(P.star,p) or P.inGui(P.hint,p) end',
    'P.hitsUi=function(p) return P.hitsFloating(p) or (P.panel.Visible and P.inGui(P.panel,p)) end',
    'P.isPlaceMouse=function(i) return i.UserInputType==Enum.UserInputType.MouseButton1 end',
    'P.canPlace=function(i,used) return P.buildKind and not used and P.isPlaceMouse(i) and not P.hitsUi(i.Position) end',
    'P.placeStart=function(i,used) if P.canPlace(i,used) then P.tapInput=i; P.tapStart=i.Position end end',
    'P.placeFinish=function(i) if i~=P.tapInput then return end; P.tapInput=nil; if P.buildKind then P.finishTap(i) end end',
    'P.finishTap=function(i) if (i.Position-P.tapStart).Magnitude<=15 then P.placeAt(i.Position) end end',
    'P.canTouchPlace=function(pos,used) return P.buildKind and not used and not P.hitsUi(pos) end',
    'P.placeTouch=function(pos,used) if P.canTouchPlace(pos,used) then P.placeAt(pos) end end',
    'game:GetService("UserInputService").InputBegan:Connect(P.placeStart)',
    'game:GetService("UserInputService").InputEnded:Connect(P.placeFinish)',
    'game:GetService("UserInputService").TouchTapInWorld:Connect(P.placeTouch)',
    'P.selectPage("person")',
    'P.star.Visible=true',
    'P.gui:SetAttribute("Ready",true)',
):
    add(statement)


def source_for(parts: list[str]) -> str:
    if parts == ["if not _G then _G={} end; _G.RE750={}"]:
        return parts[0] + "\nreturn 1\n"
    return "local P=_G.RE750\n" + "\n".join(parts) + "\nreturn 1\n"


def compiled_size(source: str) -> int:
    temp = ROOT / "panel_module_check.luau"
    temp.write_text(source, encoding="utf-8")
    result = subprocess.run(
        [str(COMPILER), "--binary", "-O0", "-g0", str(temp)],
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        check=True,
    )
    if result.stdout[0] != 14:
        raise RuntimeError(result.stderr.decode(errors="replace"))
    return len(result.stdout)


def generate() -> None:
    GENERATED.mkdir(exist_ok=True)
    modules: list[str] = [source_for([statements[0]])]
    current: list[str] = []
    for statement in statements[1:]:
        candidate = current + [statement]
        if compiled_size(source_for(candidate)) <= LIMIT:
            current = candidate
            continue
        if not current:
            raise RuntimeError(f"Statement exceeds bytecode limit: {statement}")
        modules.append(source_for(current))
        current = [statement]
        size = compiled_size(source_for(current))
        if size > LIMIT:
            raise RuntimeError(f"Statement exceeds bytecode limit ({size}): {statement}")
    if current:
        modules.append(source_for(current))

    data = bytearray()
    ranges: list[tuple[int, int]] = []
    for i, module in enumerate(modules):
        size = compiled_size(module)
        if size > LIMIT:
            raise RuntimeError(f"Module {i} has {size} bytes of bytecode")
        payload = module.encode("utf-8")
        ranges.append((len(data), len(payload)))
        data.extend(payload)
        (GENERATED / f"{i:03}.luau").write_bytes(payload)
    lines = ["#pragma once", "#include <stddef.h>", "#include <stdint.h>"]
    lines.append("static const unsigned char panel_750_module_source[] = {")
    for at in range(0, len(data), 24):
        lines.append("    " + ", ".join(f"0x{v:02x}" for v in data[at : at + 24]) + ",")
    lines.append("};")
    lines.append("static const struct { uint32_t offset; uint32_t size; } panel_750_modules[] = {")
    lines.extend(f"    {{{offset}, {size}}}," for offset, size in ranges)
    lines.append("};")
    lines.append(f"#define PANEL_750_MODULE_COUNT {len(modules)}")
    OUTPUT.write_text("\n".join(lines) + "\n", encoding="utf-8")
    package = bytearray(b"RE750PK1")
    package.extend(struct.pack("<I", len(modules)))
    for module in modules:
        payload = module.encode("utf-8")
        package.extend(struct.pack("<I", len(payload)))
        package.extend(payload)
    package.extend(struct.pack("<I", zlib.crc32(package)))
    BUNDLE.write_bytes(package)
    print(f"Generated {len(modules)} modules, {len(data)} source bytes, max bytecode {LIMIT}")


if __name__ == "__main__":
    generate()
