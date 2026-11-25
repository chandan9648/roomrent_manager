# RoomRent Manager branding

`app_icon.png` is the transparent master logo used in the Flutter app. It was
prepared from the supplied icon with the built-in imagegen tool. Android adaptive
icons use this transparent illustration over a system light/dark background.
iOS launcher icons are flattened onto an opaque background as required by iOS;
the in-app logo and splash illustration retain transparency.

Final background-removal prompt:

> Remove ALL the pale-blue outer canvas AND the large white rounded-square backing
> tile, including its outside shadow. Keep only the colorful central illustration
> (blue house with yellow key, orange bed quadrant, green rupee quadrant, white
> checklist rupee quadrant, clipboard behind and clock at upper right). Preserve
> those objects, their colors, shapes, small white borders and dimensional style
> unchanged. The final PNG must have a genuinely transparent alpha background
> everywhere outside the illustration, with no white rounded square, no colored
> backdrop, no checkerboard baked into pixels, no text. Square framing,
> illustration large and centered with about 8% safe padding around the illustration.

Regenerate the Android and iOS asset sizes on Windows:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/generate_branding_assets.ps1
```

Native splash colors follow the device appearance. Once Flutter starts, the
saved app appearance takes effect. The sun/moon button switches light/dark;
Account > Appearance also allows following the device setting.
