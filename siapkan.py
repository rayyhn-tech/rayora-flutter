"""Menyesuaikan proyek hasil `flutter create` untuk audio_service."""
import pathlib, re

m = pathlib.Path('android/app/src/main/AndroidManifest.xml')
s = m.read_text()
if 'com.ryanheise' not in s:
    s = s.replace('<manifest ', '<manifest xmlns:tools="http://schemas.android.com/tools" ', 1)
    izin = ''.join(f'    <uses-permission android:name="android.permission.{p}"/>\n'
                   for p in ['INTERNET', 'WAKE_LOCK', 'FOREGROUND_SERVICE', 'FOREGROUND_SERVICE_MEDIA_PLAYBACK'])
    s = s.replace('    <application', izin + '    <application', 1)
    s = s.replace('android:name=".MainActivity"', 'android:name="com.ryanheise.audioservice.AudioServiceActivity"', 1)
    s = s.replace('</application>', '''    <service android:name="com.ryanheise.audioservice.AudioService"
            android:foregroundServiceType="mediaPlayback"
            android:exported="true" tools:ignore="Instantiatable">
            <intent-filter><action android:name="android.media.browse.MediaBrowserService"/></intent-filter>
        </service>
        <receiver android:name="com.ryanheise.audioservice.MediaButtonReceiver"
            android:exported="true" tools:ignore="Instantiatable">
            <intent-filter><action android:name="android.intent.action.MEDIA_BUTTON"/></intent-filter>
        </receiver>
    </application>''', 1)
    s = re.sub(r'android:label="[^"]*"', 'android:label="Rayora Flutter"', s, count=1)
    assert 'AudioServiceActivity' in s, 'MainActivity tidak ditemukan di manifest'
    m.write_text(s)

p = pathlib.Path('pubspec.yaml')
s = p.read_text()
if 'assets/katalog.json' not in s:
    s = re.sub(r'(?m)^flutter:\n', 'flutter:\n  assets:\n    - assets/\n', s, count=1)
    if 'assets/\n' not in s:
        s += '\nflutter:\n  assets:\n    - assets/\n'
    s = s.replace('    - assets/\n', '    - assets/  # termasuk assets/katalog.json\n', 1)
    p.write_text(s)

# Ikon aplikasi memakai logo Rayora.
import shutil
for d in pathlib.Path('android/app/src/main/res').glob('mipmap-*dpi'):
    shutil.copy('assets/ikon.png', d / 'ic_launcher.png')
