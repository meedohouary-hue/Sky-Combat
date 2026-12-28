# SkyCombat (Godot 4.3+)
## بناء APK (يحتاج كمبيوتر)
1. نزّل Godot 4 النسخة العادية (Standard) من godotengine.org.
2. ثبّت OpenJDK 17 وAndroid Studio (منه Android SDK).
3. Editor > Editor Settings > Export > Android: حدّد مسار Java SDK ومسار Android SDK.
4. Import واختر project.godot ثم اضغط F5 للتجربة (اللمس: فعّل Project Settings > Input Devices > Pointing > Emulate Touch From Mouse).
5. Editor > Manage Export Templates > Download.
6. Project > Export > Add > Android، فعّل arm64، ثم Export Project واحفظ SkyCombat.apk (اترك Export With Debug مفعّلاً).
7. انقل الملف للهاتف، افتحه، واسمح بالتثبيت من هذا المصدر.

## خطة المراحل
1. (هذه النسخة) الطيران، الرادار، القتال، ومعاينة أولية للخرائط الأربع.
2. نماذج طائرات glTF، أصوات، قنابل عنقودية، صواريخ جو-أرض منفصلة، دخان وخطوط تتبع، مهام متعددة، تخصيص أماكن الأزرار، حفظ الإعدادات.
3. LAN: ENetMultiplayerPeer مع اكتشاف الغرف ببث UDP ومزامنة المواقع والضرر (تحتاج صلاحية INTERNET في التصدير).
