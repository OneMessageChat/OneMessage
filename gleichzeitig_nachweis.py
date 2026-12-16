#!/usr/bin/env python3
"""One Message: Server unter gleichzeitigen Angriffen (Grenzen müssen auch dann halten).
Aufruf: python3 gleichzeitig_nachweis.py   (braucht PostgreSQL und psycopg wie app_nachweis.py)"""
import psycopg,subprocess,hashlib,secrets,json,threading,os,sys
HIER=os.path.dirname(os.path.abspath(__file__)); ERG=[]
def pruef(nr,aussage,ok,info=""):
    ERG.append((nr,aussage,bool(ok),info)); print("BESTANDEN" if ok else "FEHLER   ",nr,aussage,"" if ok else f"  [{info}]",flush=True)
DB="onemessage_gleichzeitig"; subprocess.run(["dropdb","--if-exists",DB],capture_output=True); subprocess.run(["createdb",DB],check=True)
c=psycopg.connect(dbname=DB,autocommit=True)
subprocess.run(["psql","-q","-X","-v","ON_ERROR_STOP=1","-d",DB,"-f",os.path.join(HIER,"schema.sql")],check=True,capture_output=True)
def verb(ip=None):
    k=psycopg.connect(dbname=DB,autocommit=True); k.execute("select set_config('request.headers',%s,false)",(json.dumps({"x-forwarded-for":ip} if ip else {}),)); k.execute("set role anon"); return k
def ruf(k,f,*a,**kw):
    try: return k.execute(f"select * from public.{f}({','.join(['%s']*len(a))})",a).fetchall()
    except Exception as e: return "E:"+type(e).__name__+":"+str(e).split("\n")[0][:110]
sh=lambda x:hashlib.sha256(x.encode()).hexdigest()
def parallel(n,fn):
    ks=[verb() for _ in range(n)]; b=threading.Barrier(n); out=[None]*n
    def t(i): b.wait(); out[i]=fn(ks[i],i)
    ts=[threading.Thread(target=t,args=(i,)) for i in range(n)]; [t.start() for t in ts]; [t.join() for t in ts]; [k.close() for k in ks]; return out
k=verb(); U=[(secrets.token_hex(32),secrets.token_hex(16)) for _ in range(4)]
for i,t in U: ruf(k,"register",i,"KEY",t)
A,TA=U[0]; B,TB=U[1]
# 1 derselbe Einmal-Code gleichzeitig 20-mal
kette=[secrets.token_hex(32)]
for _ in range(200): kette.append(hashlib.sha256(bytes.fromhex(kette[-1])).hexdigest())
ruf(k,"chain_setup",A,TA,kette[-1]); r=parallel(20,lambda k,i:ruf(k,"login",A,kette[-2])); n=sum(not str(x).startswith("E:") for x in r); pruef("G1","Ein Einmal-Code zur Anmeldung gilt auch bei 20 gleichzeitigen Versuchen nur einmal",n==1,n)
# 2 Einmal-Schluessel nie doppelt
ok=[{"k":f"otk{i}","s":"sig"} for i in range(50)]
ruf(k,"olm_publish",B,TB,"IK","SK",json.dumps(ok),json.dumps({"k":"FB","s":"s"})); r=parallel(25,lambda k,i:ruf(k,"olm_claim2",B)); ks=[x[0][0]["k"] for x in r if not isinstance(x,str) and x[0][0]]; e=[x for x in ks if x!="FB"]; pruef("G2","25 gleichzeitige Abrufe: kein Einmal-Schlüssel doppelt, höchstens 10 pro Stunde",len(ks)==25 and len(e)==len(set(e))==10,f"{len(ks)} {len(e)} {len(set(e))}")
# 3 Pruef-Link nur einmal
tok=secrets.token_urlsafe(16); ruf(k,"verify_put",B,TB,tok,"BOX",24); r=parallel(20,lambda k,i:ruf(k,"verify_take",tok)); n=sum(x==[("BOX",)] for x in r); pruef("G3","Ein Prüf-Link lässt sich auch gleichzeitig nur einmal abholen",n==1,n)
# 4 PIN-Versuche gleichzeitig
ruf(k,"pin_setup2",B,TB,"RICHTIG","GEHEIM","d"*40); r=parallel(40,lambda k,i:ruf(k,"pin_unlock2",B,"d"*40,"falsch%d"%i)); x=ruf(k,"pin_unlock2",B,"d"*40,"RICHTIG"); pruef("G4","40 falsche PINs gleichzeitig: Das PIN-Geheimnis ist danach gelöscht",x==[(None,)],x)
# 5 Grenze pro Adresse gleichzeitig und mit gefaelschtem Kopf
def reg(k,i): k.execute("select set_config('request.headers',%s,false)",(json.dumps({"x-forwarded-for":"9.9.9.9"}),)); return ruf(k,"register",secrets.token_hex(32),"K","T"*32)
r=parallel(30,reg); n=sum(not str(x).startswith("E:") for x in r); pruef("G5","30 neue IDs gleichzeitig von einer Adresse: nur 5 gehen durch",n==5,n)
# 6 Briefkasten-Grenze
def pow_(box,env):
    h=hashlib.sha256(env.encode()).hexdigest(); i=0
    while True:
        p=format(i,"x"); d=hashlib.sha256(f"{box}:{h}:{p}".encode()).digest()
        if d[0]==0 and d[1]<4: return p
        i+=1
gr="A"*699176; ps=[(gr[:-12]+format(i,"012x"),) for i in range(40)]; ps=[(e,pow_(B,e)) for (e,) in ps]
r=parallel(40,lambda k,i:ruf(k,"inbox_put2",B,ps[i][0],ps[i][1])); n=c.execute("select sum(octet_length(env)) from inbox where box=%s",(B,)).fetchone()[0]; pruef("G6","40 große Umschläge gleichzeitig: Der Briefkasten bleibt unter 20 MB",n<=20000000,n)
c.close(); k.close(); subprocess.run(["dropdb",DB])
n=sum(e[2] for e in ERG); print(f"\nErgebnis: {n} von {len(ERG)} bestanden"); sys.exit(0 if n==len(ERG) else 1)
