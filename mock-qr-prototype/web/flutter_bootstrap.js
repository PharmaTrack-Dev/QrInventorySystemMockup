{{flutter_js}}
{{flutter_build_config}}

// Load CanvasKit from this site's own "canvaskit/" folder instead of
// Google's CDN, so the web build also works offline / on locked networks.
_flutter.loader.load({
  config: { canvasKitBaseUrl: "canvaskit/" },
});
