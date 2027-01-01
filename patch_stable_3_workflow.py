import pathlib
p = pathlib.Path(".github/workflows/build.yml")
t = p.read_text()
old = 'if "FOREGROUND_SERVICE" not in mt:'
new = '''if "WAKE_LOCK" not in mt:
              mt = mt.replace("<application", '<uses-permission android:name="android.permission.WAKE_LOCK" />\\n    <uses-permission android:name="android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS" />\\n    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />\\n    <application', 1)
        if "FOREGROUND_SERVICE" not in mt:'''
assert old in t
t = t.replace(old, new, 1)
p.write_text(t)
print("workflow OK:", "WAKE_LOCK" in t and "REQUEST_IGNORE_BATTERY_OPTIMIZATIONS" in t)
