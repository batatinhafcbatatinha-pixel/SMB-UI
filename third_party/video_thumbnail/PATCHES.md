Cópia do video_thumbnail 0.5.6 (pub.dev) com patch:
- VideoThumbnailPlugin.java: a chamada é marcada como tratada antes de gerar a miniatura. No original, uma falha na geração voltava como notImplemented, que o Dart mostra como MissingPluginException em vez do erro real.
