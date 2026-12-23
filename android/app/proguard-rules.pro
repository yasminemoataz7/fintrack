# Receipt scanning uses only the Latin ML Kit model. The plugin also refers to
# the Chinese, Devanagari, Japanese and Korean option classes, which are not
# bundled; without these lines R8 stops the release build on "Missing class".
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
