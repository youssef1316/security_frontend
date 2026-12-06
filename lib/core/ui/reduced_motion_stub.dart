/// Not on the web (the VM and `flutter test`): there is no browser setting.
bool prefersReducedMotion() => false;

/// Nothing to listen to. Returns a function that does nothing.
void Function() listenForReducedMotion(void Function(bool reduced) onChange) =>
    () {};
