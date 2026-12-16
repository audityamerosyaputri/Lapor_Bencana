{{flutter_js}}
{{flutter_build_config}}

_flutter.loader.load({
  config: {
    // Serve CanvasKit from the app bundle so startup does not depend on gstatic.
    canvasKitBaseUrl: 'canvaskit/',
  },
});
