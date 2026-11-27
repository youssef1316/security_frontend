/// Not on the web (the VM and `flutter test`): there is no tab visibility.
void Function() registerVisibilityListener(void Function() onVisible) => () {};
