# ML Kit: المكتبة بتحتوي على وحدات اختيارية (صيني/ياباني/كوري/هندي) مش مضمنة،
# فلازم نتجاهل تحذيرات R8 عنها ونحافظ على كلاسّات ML Kit.
-dontwarn com.google.mlkit.**
-keep class com.google.mlkit.** { *; }
-keep class com.google_mlkit_text_recognition.** { *; }
-keep class com.google_mlkit_commons.** { *; }
