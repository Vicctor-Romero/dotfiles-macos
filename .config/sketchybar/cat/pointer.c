// Prints "x y idle": the mouse pointer's position in screen points from the top
// left corner, and the seconds since the last key press, click or mouse movement.
// The cat uses it to hunt the pointer and to doze off when nobody is around
// (plugins/cat.sh).
// Built by items/cat.sh: clang -O2 -framework ApplicationServices pointer.c -o pointer

#include <ApplicationServices/ApplicationServices.h>
#include <stdio.h>

int main(void) {
  CGEventRef event = CGEventCreate(NULL);
  if (!event) return 1;
  CGPoint point = CGEventGetLocation(event);
  CFRelease(event);
  double idle = CGEventSourceSecondsSinceLastEventType(
      kCGEventSourceStateCombinedSessionState, kCGAnyInputEventType);
  printf("%d %d %d\n", (int)point.x, (int)point.y, (int)idle);
  return 0;
}
