local fs=require("@lune/fs") local roblox=require("@lune/roblox")
local n={}
for _,f in {"Map","Buildings","Environment","InteractiveObjects"} do
 local root=roblox.deserializeModel(fs.readFile("build/"..f..".rbxm"))[1]
 for _,d in root:GetChildren() do for _,m in d:GetChildren() do
  local c=0 if m:IsA("BasePart") then c=1 else for _,p in m:GetDescendants() do if p:IsA("BasePart") then c+=1 end end end
  local k=f.."/"..m.Name n[k]=n[k] or {0,0} n[k][1]+=1 n[k][2]+=c
 end end
end
local l={} for k,v in n do table.insert(l,{k,v[1],v[2]}) end table.sort(l,function(a,b) return a[3]>b[3] end)
for i=1,24 do if l[i] then print(string.format("%-32s %4d x  %5d",l[i][1],l[i][2],l[i][3])) end end
