import 'package:flutter/material.dart';

/// One consistent way to show a friendly error.
void showErrorSnackBar(BuildContext context, Object error) {//context bt2olha htban fen
  ScaffoldMessenger.of(context)//messagner hwa a byshow msg tht fel screen
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(error.toString()),//btgeeb al error al tale3 we t7wlo le string
        backgroundColor: Theme.of(context).colorScheme.error,//color theme btshof theme eh lw dark or light and follow it
        duration: const Duration(seconds: 6),
      ),
    );
}//hena ana bs bakhod error mn login baad ama authservice already aarto we aamlo display
