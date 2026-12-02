Cópia do flutter_vlc_player 6.0.5 (pub.dev) com patches para Flutter/AGP atuais:
- android/build.gradle: namespace declarado
- FlutterVlcPlayerPlugin.java: removido o registerWith da embedding v1
- FlutterVlcPlayer.java: numa mudança de layout só redimensiona a janela do vout (antes desconectava e reconectava a cada passada de layout, recriando o vout e voltando 500 ms no vídeo); detachViews só roda com views conectadas (safeDetach). Corrige o crash NullPointerException em AWindow.detachViews -> Surface.release.
