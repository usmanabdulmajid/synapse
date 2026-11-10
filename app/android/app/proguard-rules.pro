# ML Kit text recognition ships one recognizer per script, and the recogniser the
# app uses (Latin) references the other three — Chinese, Japanese and Korean — by
# class name in `TextRecognizer.initialize`. Those scripts are not dependencies of
# this app, so the classes are genuinely absent and R8's release build fails on
# them ("Missing classes detected while running R8"). They are unreachable at
# runtime unless a caller asks for a script this app never asks for, so the
# warning is suppressed rather than the classes added: pulling in three recognisers
# to satisfy a reference that is never followed would grow the APK and the
# licensing surface for nothing.
#
# Found in the redesign's final QA: `flutter build apk --release` failed with
# exactly those three classes missing. Debug and profile builds never ran R8, so
# the app ran on every device test without this line.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
