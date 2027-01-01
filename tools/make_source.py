"""Writes the SideStore source. Usage: make_source.py <ipa> <base-url> <version> <build> <out>"""
import json,os,sys,datetime
ipa,base,ver,build,out=sys.argv[1:6]; base=base.rstrip("/")
v=dict(version=ver,buildVersion=build,date=datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),localizedDescription="Latest build. Your data stays on the phone.",
       downloadURL=f"{base}/GlowUp.ipa",size=os.path.getsize(ipa),minOSVersion="26.0")
app=dict(name="GlowUp",bundleIdentifier="org.gnugroup.glowup",developerName="JP",subtitle="Workouts, food, one lesson a day",localizedDescription="Offline workouts, food, daily lessons, alarms and widgets.",
         iconURL=f"{base}/icon.png",tintColor="#FFB000",category="lifestyle",versions=[v],version=ver,versionDate=v["date"],downloadURL=v["downloadURL"],size=v["size"],
         appPermissions=dict(entitlements=["com.apple.security.application-groups"],privacy=dict(NSAlarmKitUsageDescription="Rings your wake-up and workout alarms.")))
json.dump(dict(name="GlowUp",identifier="org.gnugroup.glowup.source",sourceURL=f"{base}/apps.json",iconURL=f"{base}/icon.png",apps=[app],news=[]),open(out,"w"),indent=1)
