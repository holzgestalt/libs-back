/* The blend modes, filled as a rectangle with the mode given, and as a path
 * with the mode set on the graphics context.
 *
 * It needs a window server to draw at all, so it skips cleanly when there is
 * none, and it guards on the cairo graphics backend.
 */
#import <Foundation/NSObject.h>
#import "Testing.h"
#include "config.h"

#if defined(BUILD_GRAPHICS) && defined(GRAPHICS_cairo) \
  && BUILD_GRAPHICS == GRAPHICS_cairo

#import <AppKit/AppKit.h>
#import <GNUstepGUI/GSDisplayServer.h>
#include <stdlib.h>

#define SIDE 20

/* Fill the destination, draw the source over it, read the centre back. */
static NSBitmapImageRep *
composite(NSColor *dest, NSColor *source, NSCompositingOperation op,
  BOOL asPath)
{
  NSImage *image;
  NSBitmapImageRep *rep;

  image = AUTORELEASE([[NSImage alloc]
    initWithSize: NSMakeSize(SIDE, SIDE)]);
  [image lockFocus];
  NSRectFillUsingOperation(NSMakeRect(0, 0, SIDE, SIDE), NSCompositeClear);
  if (dest != nil)
    {
      [dest set];
      NSRectFillUsingOperation(NSMakeRect(0, 0, SIDE, SIDE), NSCompositeCopy);
    }
  [source set];
  if (asPath)
    {
      NSGraphicsContext *context = [NSGraphicsContext currentContext];

      [context saveGraphicsState];
      [context setCompositingOperation: op];
      [[NSBezierPath bezierPathWithRect: NSMakeRect(0, 0, SIDE, SIDE)] fill];
      [context restoreGraphicsState];
    }
  else
    {
      NSRectFillUsingOperation(NSMakeRect(0, 0, SIDE, SIDE), op);
    }
  rep = AUTORELEASE([[NSBitmapImageRep alloc]
    initWithFocusedViewRect: NSMakeRect(0, 0, SIDE, SIDE)]);
  [image unlockFocus];
  return rep;
}

static NSColor *
grey(CGFloat g, CGFloat a)
{
  return [NSColor colorWithDeviceRed: g green: g blue: g alpha: a];
}

static NSColor *
rgb(CGFloat r, CGFloat g, CGFloat b, CGFloat a)
{
  return [NSColor colorWithDeviceRed: r green: g blue: b alpha: a];
}

/* The bytes come back premultiplied, and a destination fill rounds to the
 * nearest byte, so allow two. */
static BOOL
isPixel(NSBitmapImageRep *rep, int r, int g, int b, int a)
{
  unsigned char *p;

  if (rep == nil || [rep samplesPerPixel] < 4)
    {
      return NO;
    }
  p = [rep bitmapData] + (SIDE / 2) * [rep bytesPerRow]
    + (SIDE / 2) * ([rep bitsPerPixel] / 8);
  return (abs((int)p[0] - r) <= 2 && abs((int)p[1] - g) <= 2
    && abs((int)p[2] - b) <= 2 && abs((int)p[3] - a) <= 2);
}

/* What 0.8 over 0.6 gives, from the formulas of the PDF blend modes. */
static const struct
{
  const char *name;
  NSCompositingOperation op;
  int value;
} modes[] = {
  {"multiply", NSCompositeMultiply, 122},
  {"screen", NSCompositeScreen, 235},
  {"overlay", NSCompositeOverlay, 214},
  {"darken", NSCompositeDarken, 153},
  {"lighten", NSCompositeLighten, 204},
  {"color dodge", NSCompositeColorDodge, 255},
  {"color burn", NSCompositeColorBurn, 128},
  {"soft light", NSCompositeSoftLight, 180},
  {"hard light", NSCompositeHardLight, 214},
  {"difference", NSCompositeDifference, 51},
  {"exclusion", NSCompositeExclusion, 112},
  {"hue", NSCompositeHue, 153},
  {"saturation", NSCompositeSaturation, 153},
  {"color", NSCompositeColor, 153},
  {"luminosity", NSCompositeLuminosity, 204}
};

int
main(int argc, const char **argv)
{
  unsigned i;

  START_SET("blend modes")

  NS_DURING
    {
      [NSApplication sharedApplication];
      if (nil == GSCurrentServer())
	{
	  SKIP("no window server available")
	}
    }
  NS_HANDLER
    {
      NSLog(@"the application did not start: %@", localException);
      SKIP("It looks like the GNUstep backend is not installed")
    }
  NS_ENDHANDLER

  for (i = 0; i < sizeof(modes) / sizeof(modes[0]); i++)
    {
      int v = modes[i].value;

      PASS(isPixel(composite(grey(0.6, 1.0), grey(0.8, 1.0), modes[i].op, NO),
	  v, v, v, 255), "%s of 0.8 over 0.6, as a rectangle", modes[i].name);
      PASS(isPixel(composite(grey(0.6, 1.0), grey(0.8, 1.0), modes[i].op, YES),
	  v, v, v, 255), "%s of 0.8 over 0.6, as a path", modes[i].name);
    }

  PASS(isPixel(composite(rgb(1, 1, 0, 1), rgb(0, 1, 1, 1),
      NSCompositeMultiply, YES), 0, 255, 0, 255),
    "multiply of cyan over yellow is green");

  PASS(isPixel(composite(nil, rgb(0, 0, 1, 1), NSCompositeMultiply, YES),
      0, 0, 255, 255),
    "multiply over a cleared destination shows the source");

  END_SET("blend modes")

  return 0;
}

#else

int
main(int argc, const char **argv)
{
  START_SET("blend modes")
    SKIP("back is not built with the cairo graphics backend")
  END_SET("blend modes")
  return 0;
}

#endif
