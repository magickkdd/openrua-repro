#!/usr/bin/env python3
"""P4 geometry-guided manipulation skill (one-shot per task).
Usage: p4_manipulate.py --task {nut,stack,restack,wipe} --workspace WS --out DIR [--z-offset F]
"""
import argparse, json, math, os, sys, time
from pathlib import Path
import numpy as np, cv2, rclpy
from sensor_msgs.msg import Image, CameraInfo
from cv_bridge import CvBridge
ap=argparse.ArgumentParser(); ap.add_argument("--task",required=True,choices=["nut","stack","restack","wipe"])
ap.add_argument("--workspace",default="."); ap.add_argument("--out",required=True); ap.add_argument("--z-offset",type=float,default=0.0)
a=ap.parse_args(); out=Path(a.out).resolve(); out.mkdir(parents=True,exist_ok=True); os.chdir(a.workspace)
sys.path.insert(0,str(Path(a.workspace)/"tools"/"lib")); from robot_client import RobotClient
REC=[]
def jd(o):
    if isinstance(o,np.ndarray): return o.tolist()
    if isinstance(o,(np.floating,)): return float(o)
    if isinstance(o,(np.integer,)): return int(o)
    return str(o)
def rec(k,v):
    REC.append({"t":time.time(),"k":k,"v":json.loads(json.dumps(v,default=jd))}); print(k,v,flush=True)
def R_to_quat(R):
    t=np.trace(R)
    if t>0:
        s=math.sqrt(t+1)*2; w=0.25*s; x=(R[2,1]-R[1,2])/s; y=(R[0,2]-R[2,0])/s; z=(R[1,0]-R[0,1])/s
    elif R[0,0]>R[1,1] and R[0,0]>R[2,2]:
        s=math.sqrt(1+R[0,0]-R[1,1]-R[2,2])*2; w=(R[2,1]-R[1,2])/s; x=0.25*s; y=(R[0,1]+R[1,0])/s; z=(R[0,2]+R[2,0])/s
    elif R[1,1]>R[2,2]:
        s=math.sqrt(1+R[1,1]-R[0,0]-R[2,2])*2; w=(R[0,2]-R[2,0])/s; x=(R[0,1]+R[1,0])/s; y=0.25*s; z=(R[1,2]+R[2,1])/s
    else:
        s=math.sqrt(1+R[2,2]-R[0,0]-R[1,1])*2; w=(R[1,0]-R[0,1])/s; x=(R[0,2]+R[2,0])/s; y=(R[1,2]+R[2,1])/s; z=0.25*s
    q=np.array([x,y,z,w]); return q/np.linalg.norm(q)
def quat_R(q):
    x,y,z,w=q
    return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
class Cam:
    def __init__(self,c,out): self.c=c; self.out=Path(out); self.out.mkdir(parents=True,exist_ok=True); self.br=CvBridge()
    def topics(self,cam):
        for e in self.c.manifest.get("sensors",[]):
            if e.get("kind")=="camera" and e.get("name")==cam: return e
        e=next((x for x in self.c.manifest.get("sensors",[]) if x.get("kind")=="camera_set"),None)
        return {k:(v.replace("<name>",cam) if isinstance(v,str) else v) for k,v in (e or {}).items()}
    def grab(self,cam,tag=""):
        t=self.topics(cam); got={}
        subs=[self.c.node.create_subscription(Image,t["color"],lambda m:got.setdefault("color",m),1),self.c.node.create_subscription(Image,t["depth"],lambda m:got.setdefault("depth",m),1),self.c.node.create_subscription(CameraInfo,t["info"],lambda m:got.setdefault("info",m),1)]
        end=time.monotonic()+20
        while time.monotonic()<end and len(got)<3: rclpy.spin_once(self.c.node,timeout_sec=0.1)
        for s in subs: self.c.node.destroy_subscription(s)
        rgb=self.br.imgmsg_to_cv2(got["color"],"bgr8"); d=self.br.imgmsg_to_cv2(got["depth"],"passthrough").astype(np.float64); K=np.array(got["info"].k).reshape(3,3)
        fid=got["info"].header.frame_id
        if not fid.endswith("_optical_frame"): fid=f"{cam}_optical_frame"
        tr=self.c.transform("world",fid)
        cv2.imwrite(str(self.out/f"{cam}_{tag}_{int(time.time()*1000)}.png"),rgb)
        return {"rgb":rgb,"depth":d,"K":K,"T":np.array(tr["translation"]),"q":tr["rotation"]}
def pw_of(f):
    K=f["K"]; d=f["depth"]; h,w=d.shape; u,v=np.meshgrid(np.arange(w),np.arange(h)); z=d
    pc=np.stack([(u-K[0,2])*z/K[0,0],(v-K[1,2])*z/K[1,1],z],-1); R=quat_R(f["q"]); t=f["T"]
    return (pc.reshape(-1,3)@R.T+t).reshape(h,w,3)
def move(c,pos,q,sec,label):
    tgt={"frame_id":"","position":[float(x) for x in pos],"orientation":[float(x) for x in q],"group":"panda_arm"}; ik=c.solve_ik(tgt,[])
    if ik.get("joints") is None: rec(label,"IK_FAIL"); return False
    s=c.send_trajectory(ik["joints"],sec,None); c.spin(0.3); return s.get("status")=="DONE"
def ik_ok(c,pos,q):
    tgt={"frame_id":"","position":[float(x) for x in pos],"orientation":[float(x) for x in q],"group":"panda_arm"}
    return c.solve_ik(tgt,[]).get("joints") is not None
def grip(c,pos,eff=30): return c.gripper_command(pos,eff,None)
def down_q(yaw):
    c_,s_=math.cos(yaw),math.sin(yaw)
    return R_to_quat(np.array([[c_,s_,0.0],[s_,-c_,0.0],[0.0,0.0,-1.0]]))

def do_nut(c,cam,attempt=0,corr=None,rework=0):
    if corr is None: corr=np.zeros(2)
    # from nut_insert.py (proven): detect nut+peg, grasp handle, insert
    def detect(f,lifted=False):
        hsv=cv2.cvtColor(f["rgb"],cv2.COLOR_BGR2HSV); K=f["K"]; d=f["depth"]; h,w=d.shape; u,v=np.meshgrid(np.arange(w),np.arange(h)); z=d
        pc=np.stack([(u-K[0,2])*z/K[0,0],(v-K[1,2])*z/K[1,1],z],-1); R=quat_R(f["q"]); t=f["T"]; pw=(pc.reshape(-1,3)@R.T+t).reshape(h,w,3)
        area=(np.abs(pw[:,:,0])<0.45)&(np.abs(pw[:,:,1])<0.45)&(pw[:,:,2]>0.74)&(pw[:,:,2]<1.25); tz=float(np.median(pw[:,:,2][area]))
        gold=area&(hsv[:,:,0]>=8)&(hsv[:,:,0]<=35)&(hsv[:,:,1]>70)&(hsv[:,:,2]>60)&(pw[:,:,2]>tz+0.005)
        n,lab,stats,cent=cv2.connectedComponentsWithStats(gold.astype(np.uint8),8); nut=None; peg=None
        for i in range(1,n):
            ar=int(stats[i,cv2.CC_STAT_AREA])
            if ar<80: continue
            ys,xs=np.where(lab==i); pts=pw[ys,xs]
            if not lifted and pts[:,2].max()>tz+0.10 and ar<800:
                top=pts[pts[:,2]>pts[:,2].max()-0.01]
                if top[:,0].mean()>0.1: peg={"center":top[:,:2].mean(0),"top_z":float(pts[:,2].max())}
                continue
            zmax=tz+(0.20 if lifted else 0.05)
            if ar<150 or pts[:,2].max()>zmax: continue
            mask=cv2.morphologyEx((lab==i).astype(np.uint8)*255,cv2.MORPH_CLOSE,np.ones((7,7),np.uint8)); cnts,hier=cv2.findContours(mask,cv2.RETR_CCOMP,cv2.CHAIN_APPROX_SIMPLE)
            if hier is None: continue
            best=None
            for j,cc in enumerate(cnts):
                if hier[0][j][3]!=-1:
                    aa=cv2.contourArea(cc)
                    if best is None or aa>best[0]: best=(aa,cc)
            if not best or best[0]<30: continue
            cc=best[1]; M=cv2.moments(cc); hu=M["m10"]/M["m00"]; hv=M["m01"]/M["m00"]; dd=float(d[int(hv),int(hu)]); p=np.array([(hu-K[0,2])*dd/K[0,0],(hv-K[1,2])*dd/K[1,1],dd]); hole=R@p+t
            ys,xs=np.where(lab==i); pts=pw[ys,xs]; ddv=np.linalg.norm(pts[:,:2]-hole[:2],axis=1); far=pts[ddv>0.060]
            if len(far)<10: far=pts[ddv>0.050]
            hc0=far[:,:2].mean(0); ax=hc0-hole[:2]; ax/=np.linalg.norm(ax)
            proj=(pts[:,:2]-hole[:2])@ax; tip=float(np.percentile(proj,99.0))
            tab=pts[proj>tip-0.030]
            hc=hole[:2]+ax*max(0.03,tip-0.015) if len(tab)<8 else tab[:,:2].mean(0)
            nut={"hole":hole,"axis":ax,"handle":hc,"handle_tip":float(tip),
                 "top":float(np.percentile(pts[:,2],99.5)),
                 "handle_width":float(np.percentile(np.linalg.norm(tab[:,:2]-hc,axis=1),90)*2) if len(tab)>5 else 0.0,"tz":tz}
        return nut,peg,tz
    def peg_cnt(f):
        pw=pw_of(f); hsv=cv2.cvtColor(f["rgb"],cv2.COLOR_BGR2HSV)
        gold=(hsv[:,:,0]>=8)&(hsv[:,:,0]<=35)&(hsv[:,:,1]>70)&(hsv[:,:,2]>60)
        near=((pw[:,:,0]-peg["center"][0])**2+(pw[:,:,1]-peg["center"][1])**2)<0.048**2
        band=(pw[:,:,2]>tz+0.004)&(pw[:,:,2]<tz+0.095)
        return {"n":int((gold&near&band).sum())}
    def elev_gold(f):
        pw=pw_of(f); hsv=cv2.cvtColor(f["rgb"],cv2.COLOR_BGR2HSV)
        gold=(hsv[:,:,0]>=8)&(hsv[:,:,0]<=35)&(hsv[:,:,1]>70)&(hsv[:,:,2]>60)
        m=gold&(pw[:,:,2]>tz+0.08)&(pw[:,:,2]<tz+0.35)&(np.abs(pw[:,:,0])<0.5)&(np.abs(pw[:,:,1])<0.5)
        return int(m.sum())
    # retract hand to a clear pose; try several parks until both nut and peg are visible
    qr=down_q(0.0)
    nut=peg=tz=None
    for pi,park in enumerate([np.array([0.05,0.18,1.14]),np.array([0.10,-0.18,1.10]),np.array([-0.02,0.25,1.16]),np.array([0.15,0.05,1.16])]):
        if not move(c,park,qr,6,f"retract{pi}"): continue
        f=cam.grab("birdview",f"nut_before{pi}"); nut,peg,tz=detect(f); rec(f"detect{pi}",{"nut":bool(nut),"peg":bool(peg)})
        if nut and peg: break
    if not (nut and peg):
        for camname in ("agentview","frontview","sideview"):
            try:
                fc=cam.grab(camname,f"nut_before_{camname}"); nut,peg,tz=detect(fc)
            except Exception: continue
            rec(f"detect_{camname}",{"nut":bool(nut),"peg":bool(peg)})
            if nut and peg: break
    f=cam.grab("birdview","nut_before"); nut,peg,tz=detect(f); rec("nut",nut); rec("peg",peg); rec("tz",tz)
    if not nut or not peg: return {"ok":False,"stage":"detect"}
    hole=nut["hole"]; ax=nut["axis"]; held=False; t_hole=None; qg=None
    rec("handle",nut.get("handle")); rec("handle_width",nut.get("handle_width"))
    base_off=a.z_offset-0.02
    th0=math.atan2(ax[1],ax[0]); hold_yaw=th0; cands=[]
    pref=0.0
    for dtest in (0.0,math.pi):
        handle0=hole[:2]+ax*max(0.03,float(nut.get("handle_tip",0.06)))
        qtest=down_q(th0+dtest); Rtest=quat_R(qtest); lxy=Rtest[:2,:2].T@(hole[:2]-handle0)
        hz_est=float(tz)+(float(nut.get("top",tz+0.02))-float(tz))+0.1034+0.010
        ht_est=np.array([peg["center"][0],peg["center"][1],hz_est])-Rtest@np.array([lxy[0],lxy[1],0.1034]); ht_est[2]=hz_est
        if ik_ok(c,ht_est+np.array([0,0,0.06]),qtest) and ik_ok(c,ht_est,qtest):
            pref=dtest; break
    rec("pref_yaw",round(math.degrees(th0+pref)%360.0,2))
    for dyaw in (pref,math.pi-pref if pref!=0.0 else math.pi,math.pi/2):
        for bk in (0.0,0.010,0.020):
            for zo in (0.0,-0.01):
                cands.append((bk,zo,dyaw))
    for ci,(bk,zo,dyaw) in enumerate(cands):
        handle=hole[:2]+ax*(max(0.03,float(nut.get("handle_tip",0.06))-bk))
        qc=down_q(th0+dyaw)
        zg=float(tz+0.02+0.1034+base_off+zo); preg=np.array([handle[0],handle[1],zg+0.08]); grasp=np.array([handle[0],handle[1],zg])
        grip(c,0.04); c.spin(0.5)
        if not move(c,preg,qc,5,f"pre{ci}"): continue
        if not move(c,grasp,qc,3,f"grasp{ci}"): continue
        tr=c.transform("world","panda_hand")
        grip(c,0.0); c.spin(0.7); g=c.gripper().get("gap_m"); rec(f"gap{ci}",g)
        if g is None or g<0.012 or g>0.075:
            move(c,preg,qc,3,f"reopen{ci}"); continue
        hg0=np.array(tr["translation"]); Rg0=quat_R(tr["rotation"]); t_hole0=Rg0.T@(hole-hg0)
        lk=move(c,grasp+np.array([0,0,0.12]),qc,4,f"lift{ci}")
        move(c,grasp+np.array([0.10,0,0.14]),qc,3,f"shift{ci}")
        tr_l=c.transform("world","panda_hand")
        rec(f"lift{ci}_handz",round(float(tr_l["translation"][2]),4))
        f2=cam.grab("birdview",f"nut_lifted{ci}"); nut_l,_,_=detect(f2,lifted=True); rec(f"nut_lifted{ci}",nut_l)
        fw=cam.grab("robot0_eye_in_hand",f"wrist_held{ci}")
        hsvw=cv2.cvtColor(fw["rgb"],cv2.COLOR_BGR2HSV)
        goldw=(hsvw[:,:,0]>=8)&(hsvw[:,:,0]<=35)&(hsvw[:,:,1]>70)&(hsvw[:,:,2]>60)
        n_gold=int(goldw.sum()); rec(f"wrist_gold{ci}",n_gold)
        dh=float(np.linalg.norm(np.array(tr_l["translation"][:2])-hg0[:2]))
        if nut_l:
            dn=float(np.linalg.norm(np.array(nut_l["hole"][:2])-hole[:2]))
            rec(f"follow{ci}",{"nut_dxy":round(dn,4),"hand_dxy":round(dh,4),"nut_top":round(float(nut_l.get("top",0)),4)})
        g_now=c.gripper().get("gap_m"); rec(f"hold_gap{ci}",g_now)
        gap_ok=(g_now is not None and 0.020<=g_now<=0.060)
        n_elev=elev_gold(fw); rec(f"elev_wrist{ci}",n_elev)
        lifted_ok=gap_ok and n_elev>=300
        if not lifted_ok:
            try:
                fa=cam.grab("agentview",f"nut_lifted_agent{ci}"); na=elev_gold(fa); rec(f"elev_agent{ci}",na)
                lifted_ok=gap_ok and na>=300
            except Exception: rec(f"agentview_lift_fail{ci}",True)
        if lifted_ok:
            t_hole=t_hole0; held=True; qg=qc; hold_yaw=th0+dyaw; rec("held",ci); break
        else:
            rec(f"slip{ci}",True); grip(c,0.04); c.spin(0.4); move(c,preg,qc,3,f"reset{ci}")
    if not held:
        if rework<1 and attempt==0:
            rec("rework_detect",True); return do_nut(c,cam,0,corr,rework+1)
        return {"ok":False,"stage":"empty_grasp"}
    rec("t_hole",[round(float(x),4) for x in t_hole])
    tool_off=float(hg0[2]-float(nut.get("top",hg0[2]-0.1034)))
    rec("tool_off",round(tool_off,4))
    hole_z_target=float(peg["top_z"])+0.025
    hand_z=hole_z_target+(float(hg0[2])-float(hole[2]))
    rec("release_hand_z",round(hand_z,4)); rec("hole_z_target",round(hole_z_target,4))
    base=np.array([peg["center"][0],peg["center"][1],hand_z])
    chosen=None
    dlist=[0]+[sign*k for k in range(15,181,15) for sign in (1,-1)]
    for ddeg in dlist:
        qq=down_q(hold_yaw+math.radians(ddeg)); Rt_=quat_R(qq)
        ht=base-Rt_@np.array([t_hole[0],t_hole[1],t_hole[2]]); ht[2]=hand_z; ht[:2]=ht[:2]+corr
        if ik_ok(c,ht+np.array([0,0,0.06]),qq) and ik_ok(c,ht,qq): chosen=(ddeg,qq,Rt_,ht); break
    if chosen is None:
        rec("release_unreachable",True); return {"ok":False,"stage":"release_ik"}
    ddeg,qt,Rt,hand_target=chosen
    rec("release_yaw_delta_deg",ddeg); rec("release_yaw_deg",round(math.degrees(hold_yaw+math.radians(ddeg))%360.0,2))
    rec("hand_target",[round(float(v),4) for v in hand_target])
    if abs(ddeg)>0:
        nsteps=max(1,int(math.ceil(abs(ddeg)/25.0)))
        for si in range(1,nsteps+1):
            ang_i=hold_yaw+math.radians(ddeg*si/nsteps); qs=down_q(ang_i)
            hp=np.array(c.transform("world","panda_hand")["translation"])
            okr=move(c,hp+np.array([0,0,0.03]),qs,2.0,f"rot{si}")
            rec(f"rot{si}",{"deg":round(math.degrees(ang_i)%360.0,2),"ok":bool(okr)})
    base_cnt={}
    for cname in ("agentview","frontview","sideview"):
        try: base_cnt[cname]=peg_cnt(cam.grab(cname,f"peg_base_{cname}"))
        except Exception: base_cnt[cname]=None
    rec("peg_base",base_cnt)
    ok1=move(c,hand_target+np.array([0,0,0.06]),qt,5,"above_peg")
    trr=c.transform("world","panda_hand"); hpos=np.array(trr["translation"]); fk_err=float(np.linalg.norm(hpos-hand_target))
    rec("hand@rel",[round(float(v),4) for v in hpos]); rec("fk_err",round(fk_err,4))
    if not ok1: rec("above_peg_move_failed",True)
    if fk_err>0.010:
        rec("insert_blocked",round(fk_err,4))
        base_t=hand_target.copy(); found=False
        for oi,(ox,oy) in enumerate(((0.0,0.0),(0.008,0.0),(-0.008,0.0),(0.0,0.008),(0.0,-0.008),(0.014,0.014),(-0.014,0.014),(0.014,-0.014),(-0.014,-0.014))):
            tp=base_t+np.array([ox,oy,0.0])
            move(c,tp+np.array([0,0,0.05]),qt,3.0,f"search_up{oi}")
            r=move(c,tp,qt,3.0,f"search_down{oi}")
            hp2=np.array(c.transform("world","panda_hand")["translation"]); e_try=float(np.linalg.norm(hp2-tp))
            rec(f"search{oi}",{"off":[ox,oy],"fk":round(e_try,4),"z":round(float(hp2[2]),4),"status":str(r)})
            if e_try<=0.010 and float(hp2[2])<hand_z+0.015:
                hand_target=tp; fk_err=e_try; found=True; break
        rec("search_found",found)
        if not found:
            hp2=np.array(c.transform("world","panda_hand")["translation"])
            hand_target=hp2.copy(); fk_err=0.0; rec("release_at_last_pose",[round(float(v),4) for v in hp2])
    grip(c,0.045); c.spin(1.6); rec("release_gap",c.gripper().get("gap_m")); rec("settle_spin",1.6)
    entry=c.manifest_entry("joint_trajectory"); names=entry.get("joints",[]); cur=[c.joint(n)["position"] for n in names]
    c.send_trajectory(cur,2.0,None); c.spin(0.5); c.send_trajectory(cur,2.0,None); c.spin(0.5)
    move(c,hand_target+np.array([0,0,0.10]),qt,3,"retreat"); move(c,hand_target+np.array([-0.12,0.08,0.10]),qt,4,"aside")
    move(c,np.array([0.10,-0.18,1.10]),qr,5,"verify_park")
    f2=cam.grab("birdview","nut_after"); nut2,peg2,_=detect(f2); rec("after_nut",nut2)
    err=None; peg_ev=False
    if nut2 and peg2: err=round(float(np.linalg.norm(nut2["hole"][:2]-peg2["center"])),4); rec("err_xy",err)
    for cname in ("agentview","frontview","sideview","birdview"):
        try: fv=cam.grab(cname,f"after_{cname}")
        except Exception: continue
        st=peg_cnt(fv); bc=base_cnt.get(cname)
        rec(f"peg_gold_{cname}",{"after":st,"base":bc})
        if bc and st["n"]>bc["n"]+350: peg_ev=True
    if (nut2 and peg2 and err is not None and err<0.03) or peg_ev:
        return {"ok":True,"stage":"insert","err_xy":err,"attempt":attempt,"on_peg_evidence":peg_ev}
    if nut2 is None:
        rec("nut_hidden_after_release",True)
        if peg_ev:
            return {"ok":True,"stage":"insert_released","err_xy":None,"attempt":attempt,"on_peg_evidence":True}
        if attempt<2:
            rec("retry_insert",attempt+1)
            return do_nut(c,cam,attempt+1,corr)
        return {"ok":False,"stage":"insert_unverified","err_xy":None,"attempt":attempt}
    if attempt<2 and nut2 is not None and peg2 is not None:
        delta=np.array(nut2["hole"][:2])-np.array(peg2["center"])
        newcorr=np.clip(corr-delta,-0.04,0.04)
        trial=np.array([peg2["center"][0],peg2["center"][1],hand_z])-Rt@np.array([t_hole[0],t_hole[1],tool_off]); trial[2]=hand_z; trial[:2]=trial[:2]+newcorr
        if ik_ok(c,trial,qt):
            rec("retry_insert",attempt+1); rec("corr",[round(float(v),4) for v in newcorr])
            return do_nut(c,cam,attempt+1,newcorr)
        rec("retry_unreachable",True)
    return {"ok":False,"stage":"insert","err_xy":err,"attempt":attempt}

def do_stack(c,cam):
    def cubes(f):
        pw=pw_of(f); hsv=cv2.cvtColor(f["rgb"],cv2.COLOR_BGR2HSV)
        area=(np.abs(pw[:,:,0])<0.40)&(np.abs(pw[:,:,1])<0.40)&(pw[:,:,2]>0.74)&(pw[:,:,2]<1.15); tz=float(np.median(pw[:,:,2][area]))
        masks={"red":area&(((hsv[:,:,0]<12)|(hsv[:,:,0]>168))&(hsv[:,:,1]>70)&(hsv[:,:,2]>35))&(pw[:,:,2]>tz+0.004),
               "green":area&(hsv[:,:,0]>35)&(hsv[:,:,0]<95)&(hsv[:,:,1]>60)&(hsv[:,:,2]>35)&(pw[:,:,2]>tz+0.004)}
        out={}
        for name,m in masks.items():
            n,lab,stats,cent=cv2.connectedComponentsWithStats(m.astype(np.uint8),8); best=None
            for i in range(1,n):
                ar=int(stats[i,cv2.CC_STAT_AREA])
                if ar<30: continue
                ys,xs=np.where(lab==i); pts=pw[ys,xs]
                if best is None or ar>best["area"]:
                    topz=float(np.percentile(pts[:,2],95)); top=pts[pts[:,2]>topz-0.006]; xy=top[:,:2].mean(0)
                    q=top[:,:2]-xy; C=q.T@q/len(q); w_,v_=np.linalg.eigh(C); ax=v_[:,-1]; yaw=math.atan2(ax[1],ax[0])
                    best={"area":ar,"xy":xy,"top":topz,"yaw":yaw,"h":topz-tz,"ext":float(np.percentile(np.linalg.norm(q,axis=1),90)*2)}
            out[name]=best
        return out,tz
    Rr=np.column_stack([np.array([1,0,0]),np.array([0,1,0]),np.array([0,0,-1.0])]); qr=R_to_quat(Rr)
    move(c,np.array([0.05,0.18,1.14]),qr,6,"retract")
    f=cam.grab("birdview","stack_before"); cb,tz=cubes(f); rec("cubes",cb); rec("tz",tz)
    red=cb.get("red"); green=cb.get("green")
    if not red or not green:
        for cname in ("agentview","frontview","sideview"):
            try: fc=cam.grab(cname,f"stack_before_{cname}"); cb2,tz2=cubes(fc)
            except Exception: continue
            rec(f"cubes_{cname}",cb2)
            if cb2.get("red") and cb2.get("green"):
                cb,tz=cb2,tz2; red=cb.get("red"); green=cb.get("green"); break
    if not red or not green: return {"ok":False,"stage":"detect"}
    th=red["yaw"]; u=np.array([math.cos(th),math.sin(th),0]); v=np.array([-math.sin(th),math.cos(th),0]); R=np.column_stack([u,v,(0,0,-1)]); q=R_to_quat(R)
    half=red["ext"]/2; z=float(red["top"]-half+0.1034+a.z_offset); pre=np.array([red["xy"][0],red["xy"][1],z+0.08]); grasp=np.array([red["xy"][0],red["xy"][1],z])
    grip(c,0.04); c.spin(0.6); move(c,pre,q,5,"pre"); move(c,grasp,q,3,"grasp")
    tr=c.transform("world","panda_hand"); grip(c,0.0); c.spin(0.8); g=c.gripper().get("gap_m"); rec("gap",g)
    if g is None or g<0.012 or g>0.075: return {"ok":False,"stage":"empty_grasp","gap":g}
    move(c,grasp+np.array([0,0,0.08]),q,4,"lift")
    red_center=np.array([red["xy"][0],red["xy"][1],red["top"]-half]); hg=np.array(tr["translation"]); Rg=quat_R(tr["rotation"]); t_red=Rg.T@(red_center-hg)
    target=np.array([green["xy"][0],green["xy"][1],green["top"]+half])-R@t_red
    move(c,np.array([target[0],target[1],target[2]+0.10]),q,6,"above_green"); move(c,target,q,4,"place")
    grip(c,0.04); c.spin(0.8); rec("release",c.gripper().get("gap_m"))
    entry=c.manifest_entry("joint_trajectory"); names=entry.get("joints",[]); cur=[c.joint(n)["position"] for n in names]; c.send_trajectory(cur,1.5,None); c.spin(0.4)
    move(c,target+np.array([0,0,0.12]),q,3,"retreat"); move(c,target+np.array([-0.10,-0.10,0.12]),q,4,"aside")
    return {"ok":True,"stage":"place"}

def do_restack(c,cam):
    def cubes(f):
        pw=pw_of(f); hsv=cv2.cvtColor(f["rgb"],cv2.COLOR_BGR2HSV)
        area=(np.abs(pw[:,:,0])<0.40)&(np.abs(pw[:,:,1])<0.40)&(pw[:,:,2]>0.74)&(pw[:,:,2]<1.15); tz=float(np.median(pw[:,:,2][area]))
        masks={"red":area&(((hsv[:,:,0]<12)|(hsv[:,:,0]>168))&(hsv[:,:,1]>70)&(hsv[:,:,2]>35))&(pw[:,:,2]>tz+0.004),
               "green":area&(hsv[:,:,0]>35)&(hsv[:,:,0]<95)&(hsv[:,:,1]>60)&(hsv[:,:,2]>35)&(pw[:,:,2]>tz+0.004)}
        out={}
        for name,m in masks.items():
            n,lab,stats,cent=cv2.connectedComponentsWithStats(m.astype(np.uint8),8); best=None
            for i in range(1,n):
                ar=int(stats[i,cv2.CC_STAT_AREA])
                if ar<30: continue
                ys,xs=np.where(lab==i); pts=pw[ys,xs]
                if best is None or ar>best["area"]:
                    topz=float(np.percentile(pts[:,2],95)); top=pts[pts[:,2]>topz-0.006]; xy=top[:,:2].mean(0)
                    q=top[:,:2]-xy; C=q.T@q/len(q); w_,v_=np.linalg.eigh(C); ax=v_[:,-1]; yaw=math.atan2(ax[1],ax[0])
                    best={"area":ar,"xy":xy,"top":topz,"yaw":yaw,"h":topz-tz,"ext":float(np.percentile(np.linalg.norm(q,axis=1),90)*2)}
            out[name]=best
        return out,tz
    Rr=np.column_stack([np.array([1,0,0]),np.array([0,1,0]),np.array([0,0,-1.0])]); qr=R_to_quat(Rr)
    move(c,np.array([0.05,0.18,1.14]),qr,6,"retract")
    f=cam.grab("birdview","rs_before"); cb,tz=cubes(f); rec("cubes",cb); rec("tz",tz)
    red=cb.get("red"); green=cb.get("green")
    if not green: return {"ok":False,"stage":"detect"}
    top=green; th=top["yaw"]; u=np.array([math.cos(th),math.sin(th),0]); v=np.array([-math.sin(th),math.cos(th),0]); Rg=np.column_stack([u,v,(0,0,-1)]); qg=R_to_quat(Rg)
    zg=float(top["top"]-top["ext"]/2+0.1034+a.z_offset); pre=np.array([top["xy"][0],top["xy"][1],zg+0.08]); grasp=np.array([top["xy"][0],top["xy"][1],zg])
    grip(c,0.04); c.spin(0.6); move(c,pre,qg,5,"pre_green"); move(c,grasp,qg,3,"grasp_green")
    grip(c,0.0); c.spin(0.8); g=c.gripper().get("gap_m"); rec("gap_green",g)
    if g is None or g<0.012 or g>0.075: return {"ok":False,"stage":"empty_grasp_green","gap":g}
    move(c,grasp+np.array([0,0,0.08]),qg,4,"lift_green")
    off=float(zg-(top["top"]-top["ext"]/2))
    dirs=[]
    if red:
        dv=np.array([top["xy"][0]-red["xy"][0],top["xy"][1]-red["xy"][1],0.0]); dv/= (np.linalg.norm(dv)+1e-9)
        dirs=[dv,np.array([-dv[1],dv[0],0.0]),np.array([dv[1],-dv[0],0.0])]
    else:
        dirs=[np.array([1.0,0,0]),np.array([0,1.0,0]),np.array([-1.0,0,0])]
    tgt=None; place_z=float(tz+top["ext"]/2+off)
    for dv in dirs:
        cand=np.array([top["xy"][0]+0.16*dv[0],top["xy"][1]+0.16*dv[1],place_z])
        if abs(cand[0])>0.33 or abs(cand[1])>0.30: continue
        if ik_ok(c,cand,qg): tgt=cand; break
    if tgt is None: return {"ok":False,"stage":"no_aside_target"}
    rec("aside_target",[round(float(v),4) for v in tgt])
    mv1=move(c,tgt+np.array([0,0,0.08]),qg,5,"above_aside"); mv2=move(c,tgt,qg,4,"aside_place")
    grip(c,0.05); c.spin(0.8); gopen=c.gripper().get("gap_m"); rec("release_green",gopen)
    if gopen is not None and gopen<0.030:
        grip(c,0.06); c.spin(0.6); gopen=c.gripper().get("gap_m"); rec("release_green_retry",gopen)
    if not (mv1 and mv2) or (gopen is not None and gopen<0.030):
        return {"ok":False,"stage":"release_aside_failed","gap":gopen}
    move(c,tgt+np.array([0,0,0.10]),qg,3,"retreat_green")
    qh=R_to_quat(np.column_stack([np.array([1,0,0]),np.array([0,1,0]),np.array([0,0,-1.0])]))
    move(c,np.array([0.02,0.20,1.02]),qh,5,"retract_high")
    f2=cam.grab("birdview","rs_mid"); cb2,_=cubes(f2); rec("mid",cb2)
    red=cb2.get("red"); green=cb2.get("green")
    if not red or not green: return {"ok":False,"stage":"mid_detect"}
    th=red["yaw"]; u=np.array([math.cos(th),math.sin(th),0]); v=np.array([-math.sin(th),math.cos(th),0]); Rr=np.column_stack([u,v,(0,0,-1)]); qr=R_to_quat(Rr)
    zr=float(red["top"]-red["ext"]/2+0.1034+a.z_offset); pre2=np.array([red["xy"][0],red["xy"][1],zr+0.08]); grasp2=np.array([red["xy"][0],red["xy"][1],zr])
    grip(c,0.04); c.spin(0.6); move(c,pre2,qr,5,"pre_red"); move(c,grasp2,qr,3,"grasp_red")
    grip(c,0.0); c.spin(0.8); g2=c.gripper().get("gap_m"); rec("gap_red",g2)
    if g2 is None or g2<0.012 or g2>0.075: return {"ok":False,"stage":"empty_grasp_red","gap":g2}
    move(c,grasp2+np.array([0,0,0.08]),qr,4,"lift_red")
    tr2=c.transform("world","panda_hand"); hg2=np.array(tr2["translation"]); Rg2=quat_R(tr2["rotation"])
    red_center=np.array([red["xy"][0],red["xy"][1],red["top"]-red["ext"]/2]); t_red=Rg2.T@(red_center-hg2)
    tg=np.array([green["xy"][0],green["xy"][1],green["top"]+red["ext"]/2])-Rg2@t_red
    mv3=move(c,tg+np.array([0,0,0.10]),qr,5,"above_green"); mv4=move(c,tg,qr,4,"place")
    if not (mv3 and mv4):
        return {"ok":False,"stage":"place_motion_failed"}
    grip(c,0.05); c.spin(0.8); gro=c.gripper().get("gap_m"); rec("release_red",gro)
    if gro is not None and gro<0.030:
        grip(c,0.06); c.spin(0.6); rec("release_red_retry",c.gripper().get("gap_m"))
    move(c,tg+np.array([0,0,0.12]),qr,3,"retreat_red"); move(c,tg+np.array([-0.12,0.08,0.12]),qr,4,"aside_red")
    return {"ok":True,"stage":"place"}

def do_wipe(c,cam):
    def stain(f):
        pw=pw_of(f); hsv=cv2.cvtColor(f["rgb"],cv2.COLOR_BGR2HSV)
        area=(np.abs(pw[:,:,0])<0.45)&(np.abs(pw[:,:,1])<0.45)&(pw[:,:,2]>0.80)&(pw[:,:,2]<1.10); tz=float(np.median(pw[:,:,2][area]))
        m=area&(((hsv[:,:,0]<30)|(hsv[:,:,0]>150))&(hsv[:,:,1]>65)&(hsv[:,:,2]>15)&(hsv[:,:,2]<130))
        n,lab,stats,cent=cv2.connectedComponentsWithStats(m.astype(np.uint8),8); best=None
        for i in range(1,n):
            ar=int(stats[i,cv2.CC_STAT_AREA])
            if ar<50: continue
            ys,xs=np.where(lab==i); pts=pw[ys,xs]
            if best is None or ar>best["area"]: best={"area":ar,"pts":pts}
        if not best: return None,tz
        pts=best["pts"]; mn=np.percentile(pts[:,:2],0.5,axis=0); mx=np.percentile(pts[:,:2],99.5,axis=0)
        return {"center":pts[:,:2].mean(0),"min":mn,"max":mx,"area":best["area"]},tz
    R=np.column_stack([np.array([1,0,0]),np.array([0,1,0]),np.array([0,0,-1.0])]); q=R_to_quat(R)
    move(c,np.array([0.05,0.10,1.10]),q,6,"retract")
    f=cam.grab("birdview","wipe_before"); st,tz=stain(f); rec("stain",st); rec("tz",tz)
    if not st: return {"ok":False,"stage":"detect"}
    hz=tz+0.020+a.z_offset; pad=0.030
    rec("tool_plane_z",round(hz-0.107,4)); fail=0; st2=st
    for p in range(2):
        if not st2: break
        xmin,xmax=st2["min"][0]-pad,st2["max"][0]+pad; ymin,ymax=st2["min"][1]-pad,st2["max"][1]+pad
        rec(f"bbox{p}",[round(xmin,3),round(xmax,3),round(ymin,3),round(ymax,3)])
        move(c,np.array([(xmin+xmax)/2,ymin,hz+0.06]),q,5,f"approach{p}")
        xs=np.arange(xmin,xmax+0.001,0.040)
        for i,x in enumerate(xs):
            yarr=np.arange(ymin,ymax+0.001,0.030); yarr=yarr if i%2==0 else yarr[::-1]
            move(c,np.array([x,yarr[0],hz+0.04]),q,3,f"wipe_approach{p}")
            for y in yarr:
                ok=move(c,np.array([x,y,hz]),q,2.0,"wipe")
                if not ok: fail+=1
            move(c,np.array([x,yarr[-1],hz+0.04]),q,2.5,f"wipe_up{p}")
        f2=cam.grab("birdview",f"wipe_after{p}"); st2,tz2=stain(f2); rec(f"stain_after{p}",st2)
        if st2 is not None and st2["area"]<=60: st2=None
    rec("fail",fail)
    return {"ok":(st2 is None and fail<10),"stage":"wipe","fail":fail,"remaining":st2 is not None}

c=RobotClient(); cam=Cam(c,out); res={}
try:
    t0=time.time()
    if a.task=="nut": res=do_nut(c,cam)
    elif a.task=="stack": res=do_stack(c,cam)
    elif a.task=="restack": res=do_restack(c,cam)
    elif a.task=="wipe": res=do_wipe(c,cam)
    res["wall"]=round(time.time()-t0,2)
    res["task"]=a.task
    (out/"result.json").write_text(json.dumps(res,indent=1,default=jd))
    (out/"receipt.jsonl").write_text("\n".join(json.dumps(r,ensure_ascii=False) for r in REC)+"\n")
    print("RESULT",json.dumps(res,ensure_ascii=False),flush=True)
finally:
    c.close()
