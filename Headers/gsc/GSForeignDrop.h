/* GSForeignDrop.h - drags from applications that aren't GNUstep's

   Copyright (C) 2026 Free Software Foundation, Inc.

   This file is part of the GNUstep Backend.

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2 of the License, or (at your option) any later version.

   This library is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
   Lesser General Public License for more details.

   You should have received a copy of the GNU Lesser General Public
   License along with this library; see the file COPYING.LIB.
   If not, see <http://www.gnu.org/licenses/> or write to the
   Free Software Foundation, 51 Franklin Street, Fifth Floor,
   Boston, MA 02110-1301, USA.
*/

#ifndef _GSForeignDrop_h_INCLUDE
#define _GSForeignDrop_h_INCLUDE

#include <Foundation/NSArray.h>
#include <Foundation/NSCharacterSet.h>
#include <Foundation/NSData.h>
#include <Foundation/NSString.h>
#include <Foundation/NSURL.h>
#include <AppKit/NSPasteboard.h>

/* How long to wait for another application to send what it drags. */
#define GSForeignDropTimeout 1.0

static inline NSString *
GSForeignDropString(NSData *data)
{
  NSString *s;

  if (data == nil)
    {
      return nil;
    }
  s = [[NSString alloc] initWithData: data encoding: NSUTF8StringEncoding];
  if (s == nil)
    {
      s = [[NSString alloc] initWithData: data
				encoding: NSISOLatin1StringEncoding];
    }
  return AUTORELEASE(s);
}

/* The URLs of a text/uri-list: one on each line, with # before comments. */
static inline NSArray *
GSForeignDropURLs(NSData *uriList)
{
  NSMutableArray *urls = [NSMutableArray array];
  NSCharacterSet *space = [NSCharacterSet whitespaceAndNewlineCharacterSet];
  NSEnumerator	 *lines;
  NSString	 *line;

  lines = [[GSForeignDropString(uriList) componentsSeparatedByString: @"\n"]
    objectEnumerator];
  while ((line = [lines nextObject]) != nil)
    {
      NSURL *url;

      line = [line stringByTrimmingCharactersInSet: space];
      if ([line length] == 0 || [line hasPrefix: @"#"])
	{
	  continue;
	}
      url = [NSURL URLWithString: line];
      if (url != nil)
	{
	  [urls addObject: url];
	}
    }
  return urls;
}

/* A pasteboard with what another application drags.  It isn't NSDragPboard:
 * when that one changes, gpbs takes the X selection the data comes from. */
static inline NSPasteboard *
GSForeignDropPasteboard(NSData *uriList, NSData *text)
{
  static NSPasteboard *pb = nil;
  NSMutableArray      *types = [NSMutableArray array];
  NSMutableArray      *files = [NSMutableArray array];
  NSArray	      *urls = GSForeignDropURLs(uriList);
  NSString	      *string = GSForeignDropString(text);
  NSEnumerator	      *e = [urls objectEnumerator];
  NSURL		      *url;

  while ((url = [e nextObject]) != nil)
    {
      if ([url isFileURL] && [[url path] length] > 0)
	{
	  [files addObject: [url path]];
	}
    }
  if ([files count] > 0)
    {
      [types addObject: NSFilenamesPboardType];
    }
  if ([urls count] > 0)
    {
      [types addObject: NSURLPboardType];
    }
  if (string != nil)
    {
      [types addObject: NSStringPboardType];
    }

  if (pb == nil)
    {
      pb = RETAIN([NSPasteboard pasteboardWithUniqueName]);
    }
  [pb declareTypes: types owner: nil];
  if ([files count] > 0)
    {
      [pb setPropertyList: files forType: NSFilenamesPboardType];
    }
  if ([urls count] > 0)
    {
      [pb setString: [[urls objectAtIndex: 0] absoluteString]
	    forType: NSURLPboardType];
    }
  if (string != nil)
    {
      [pb setString: string forType: NSStringPboardType];
    }
  return pb;
}

#endif
