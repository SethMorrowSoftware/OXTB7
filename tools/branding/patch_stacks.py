#!/usr/bin/env python3
"""Put OXTB7's name where the IDE's binary stacks show OXT Lite 7's.

  python3 tools/branding/patch_stacks.py          change the stacks
  python3 tools/branding/patch_stacks.py --check  fail if one is not changed

Every change replaces bytes with the same number of bytes, inside a
script, a label or a field's text, so no length stored in the stack file
moves and nothing else in the file changes: the stacks open as before, in
every engine that opened them. (Saving them with the engine instead would
rewrite their font tables for the platform that saved them.) A change
that replaces a whole handler (REGIONS) is padded to the old length with
a comment line of spaces just above the handler's "end". Each text to
replace must be found exactly as often as the table says, or be replaced
already, so a stack that has changed in another way stops the script
instead of being changed blindly.

What changes for users (all in the IDE; nothing a user's stack reads or
sets):
  - the menu bar window is titled "OXTB7 <version>"; Preferences, the file
    associations dialog and the About box's stored text say OXTB/OXTB7;
  - the IDE's preferences file is oxtb7.rev (it was oxtl7.rev): when there
    is none yet, OXT Lite 7's oxtl7.rev is copied to it on the first start,
    so settings carry over and OXT Lite 7 keeps its own file;
  - on Windows, .oxtstack and .oxtscript are associated with OXTB7 through
    classes of its own (OXTBStack, OXTBScriptOnlyStack);
  - the logs and crash reports are named OXTB... (kProductName);
  - the user folder (plugins, externals) is "My OXTB" (Linux ~/my_oxtb);
    while it does not exist and OXT Lite 7's "My OXTL" (~/my_oxtl) does,
    that one stays in use, so nothing a user put there is lost. The IDE
    makes My OXTB as it starts, with a Plugins and an Externals folder in
    it (REGIONS): it was named in Preferences and the log, but nothing
    made it. A folder chosen in Preferences, and My OXTL, are left alone;
  - the menu bar window's _revSizeToolbarButtons hands the toolbar's
    pictures and spacing to libraries/oxtbtoolbar.livecodescript;
  - the Tools palette's preOpenStack hands the tools' pictures to the same
    library (oxtbToolsSetup), in room made by dropping commented-out code;
  - Preferences > Appearance asks the same library for its "Toolbar look"
    menu (oxtbPrefsAppearance), in room made the same way;
  - the About box's words keep their grey in the IDE's dark look
    (lookAndFeel "Dark", macOS and Windows in dark mode), which takes no
    colour from a card and drew them white on the box's white picture:
    each field is given the grey it inherits. The room is the branch for
    engines before 7, which never runs;
  - the Help menu is built and answered by libraries/oxtbhelp.livecodescript,
    and the About box is titled "About OXTB7" with OXTB7's edition and
    copyright line, its About | Legal links in the colour of the look
    chosen (oxtbAccent) in place of LiveCode's Community green;
  - the Start Center's preOpenStack sends oxtbStartCenterSetup to the same
    library (OXTB7's links' words and pictures) in place of OXT Lite 7's
    call of setStackTheme, a handler no library has, whose error stopped
    the Start Center before its card's preOpenCard; its launchResource
    hands every link but the sample projects to oxtbStartCenterLaunch, in
    the room of LiveCode's links to its own pages;
  - revCore's ideCoreEditionColour, the colour the Start Center draws its
    pictures and links in, is the colour of the look chosen in Preferences
    (oxtbAccent) in place of LiveCode's Community edition green;
  - the menu bar window's sortButtonWidths, which sizes its menus' titles
    on Linux and Windows when its card opens, sizes the toolbar's own menus
    (REGIONS): OXT Lite 7's read a group "Menubar" of the defaultStack,
    which no stack has, and its error stopped the handler that had opened
    the card, the Dictionary's close or the Property Inspector's open;
  - the Project Browser takes the place Preferences kept for it only when
    there is one: on a first start it set its rect to empty, and the error
    ended its preOpenStack before it registered for the IDE's messages, so
    it opened empty;
  - View > "OXTB7 UI Elements in Lists" (it said LiveCode), which the menu
    bar still answers under LiveCode's name too; the Script Editor's Help
    menu has "About OXTB7", and hands its items but Documentation Pane to
    libraries/oxtbhelp, so its User Guide is OXTB7's too; Preferences, the Standalone Settings and the
    Application Browser say OXTB7 where they said Revolution or LiveCode;
  - the Resource Center's preOpenStack has the same library give its
    pages OXTB7's words (oxtbResourceCenterSetup), and its links, and the
    toolbar's hidden Tutorials button, go to www.openxtalk.org in place of
    LiveCode's lessons portal, which is gone. Its pages' stacks open from
    the files the same library finds (oxtbResourceFind: the Sample
    Projects' and two Tutorials' stacks come with OXTB7, in Resources),
    and a page whose file is not there offers none (actionUpdate,
    resourceAvailable and resourceLaunch, REGIONS): each offered a
    download from RunRev's servers, which are gone, and then tried to
    open the file it had not got. A page's words keep clear of its scroll
    bar (contentUpdateSize, REGIONS): each field was made 15 pixels
    narrower than the page and centred on it, so its words ran under the
    scroll bar, 20 pixels wide, and lost their last letters. It is
    narrower by twice what it takes for the words to end 3 pixels short
    of the scroll bar, and by 15 at least, as before;
  - Preferences' Updates pane opens on a first start (REGIONS): it set each
    checkbox's hilite to its setting, which a first start has not, and the
    error stopped the pane's preOpenCard; one not set is unchecked.
    Preferences and the file associations dialog say OXTB7 where they said
    OXTL or Revolution, and four labels cut off on Linux are shorter;
  - the Script Editor's colours read on its field's dark background while
    the IDE is dark and no background colour is chosen (seForDark, called
    by seColorizationInit; REGIONS): each dark RGB colour of the scheme is
    lightened and black is light grey. Its "no colorization" scheme is
    built by loops in place of its literal, the same 26 lines, for the
    room;
  - revCore's ideCoreFolderPath gives the Start Center's wordmark with a
    light "B" (logo-dark.png) while the IDE is dark (REGIONS);
  - the Dictionary's preOpenStack ends by sending oxtbDictionarySetup to
    the Help library, which gives its list's alternate rows a grey while
    the IDE is dark, in place of the data grid library's dark navy, the
    colour of a selected row;
  - the Project Browser colours itself as it opens (reColorStack): it
    opened in the light colours it was saved with, whatever the IDE's;
  - the Script Editor's menus are each as wide as their title on Linux and
    Windows (sizeMenubarButtons, which nothing sent, now sent by its
    group's resize; REGIONS), and its docs pane's two buttons are wider
    for those fonts, its links light blue while the IDE is dark in place
    of the olive it was saved with (its metricsInit; REGIONS);
  - the Dictionary's "User contributed notes" bar (LiveCode's notes, kept
    on RunRev's servers, which are gone) is hidden, and an entry shown no
    longer asks those servers for its notes; while the IDE is dark its
    entries' headings and syntax are a lighter grey, #B0B0B0;
  - the IDE's app icon (revgeneralicons.rev's lc-32.png and lc-64.png,
    which home.rev makes the app icon, the one Linux shows for the IDE's
    windows) is OXTB7's icon in place of OXT Lite 7's "OXT L7", and the
    Inspector's Blending pane previews its inks on OXTB7's icon in place
    of Revolution's "RR" logo (PICTURES): the pane put back its logo from
    a custom property each time it opened, so it now puts back the
    picture of its own image "OXTB7 Logo Large 64px.png" (that image was
    "Revolution Logo Large.png");
  - the Standalone Settings' title names the pane by its tab's label, so
    it says "Linux" and "macOS" (the front script's oxtbStandaloneNames
    sets those labels) where it said "Unix" and "OS X";
  - the script error window's words read while the IDE is dark (REGIONS):
    it coloured the newest error black and older ones dark grey, on the
    dark theme's dark grey field. Its oxtbErrorWords gives those colours
    while the IDE is light, as before, and the theme's words and a
    lighter grey (150,150,150) while it is dark. The room is a line whose
    colour the next line always replaced, and commented-out code;
  - Preferences > Compatibility no longer downloads Revolution 2.8.1's
    database drivers (REGIONS, and the address its installer came from):
    Download Now fetched a stack from OXT Lite 7's www.openxtalk.net and
    ran it. The pane says why there is none; drivers already installed are
    offered and used as before;
  - the sample plugin (Development > Plugins > revExample) names OXTB7
    where it named Revolution, its label "Transcript message" says
    "xTalk message", and its Help card points to the OpenXTalk forums in
    place of RunRev's use-revolution mailing list;
  - Navigator (Development > Plugins), Geoff Canyon's plugin of 2003: its
    notes name OXTB7 or the 2.0 IDE where they named Revolution, and no
    longer say its DO command needs a licensed copy of Revolution. His
    name, his site and his dated notes are kept, and so is every script;
  - the Message Watcher's Message Type field starts after its label's
    words (REGIONS): it started 10 pixels inside the label, where Linux's
    fonts put the colon, so the words touched its border. Where they are
    narrower it stays where it was; the room is a width the next line
    always replaced, set again by the field's rect.

A picture (PICTURES) is replaced by the same number of bytes too: the
new PNG is shorter, and a tEXt chunk (a "Comment" of spaces) before its
IEND makes it as long as the old one. A PNG reader skips that chunk.
"""

import hashlib
import os
import struct
import sys
import zlib

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, '..', '..'))
TOOLSET = os.path.join(REPO, 'ide', 'Tools', 'Toolset')


def same(old, new, count=1):
    """(old, new, count), new padded with spaces at its end to old's
    length: for a whole string of a stack (a label, a tooltip, a field's
    text, a message's words), whose end is where the padding goes"""
    if len(new) > len(old):
        raise SystemExit('%r is longer than %r' % (new[:40], old[:40]))
    return (old, new + b' ' * (len(old) - len(new)), count)


def same_line(old, new, count=1):
    """same(), for the end of a script line: new padded with spaces before
    its newline"""
    if len(new) > len(old) or not old.endswith(b'\n') or not new.endswith(b'\n'):
        raise SystemExit('%r does not fit %r' % (new[:40], old[:40]))
    return (old, new[:-1] + b' ' * (len(old) - len(new)) + b'\n', count)


def same_utf16(old, new, count=1):
    """same(), for words a field keeps as UTF-16 (big-endian), as a field
    whose text was ever Unicode does: new padded with spaces at its end"""
    old, new = old.encode('utf-16-be'), new.encode('utf-16-be')
    if len(new) > len(old):
        raise SystemExit('%r is longer than %r' % (new[:40], old[:40]))
    return (old, new + ' '.encode('utf-16-be') * ((len(old) - len(new)) // 2), count)


def same_right(old, new, count=1):
    """same(), padded at its start: for a right-aligned label, whose
    spaces before its words show as nothing"""
    if len(new) > len(old):
        raise SystemExit('%r is longer than %r' % (new[:40], old[:40]))
    return (old, b' ' * (len(old) - len(new)) + new, count)


def same_label(old, new, tail, count=1):
    """same() for lines of a menu's text: new padded with spaces at the
    end of its last label, then tail (the line ends and lines after it)"""
    if len(new) + len(tail) > len(old):
        raise SystemExit('%r is longer than %r' % (new[:40], old[:40]))
    return (old, new + b' ' * (len(old) - len(new) - len(tail)) + tail, count)


def lines(old, new):
    """new, script lines that replace the script lines old, made as long
    as old with a comment line of spaces after them"""
    if len(new) + 6 > len(old) or not new.endswith(b'\n'):
        raise SystemExit('%r is too long to replace %r' % (new[:40], old[:40]))
    return new + b'   --' + b' ' * (len(old) - len(new) - 6) + b'\n'


# The Project Browser's preOpenStack set its rect to the one Preferences
# kept, which a first start has not: the error ended the handler before
# registerForMessages, so the browser stayed empty (until closed once).
# And it opened in the colours it was saved in, light, whatever the IDE's:
# only a change of the IDE's colours while it was open (ideMessageRecolor)
# sent its reColorStack, so in a dark IDE its rows were dark with black
# words on a light window. It now colours itself as it opens.
PROJECT_BROWSER_RECT = lines(
    b'   set the rect of me to the cProjectBrowserRect of stack "revPreferences"\n   \n'
    b'   ## If the Project Browser is off screen the replace it\n',
    b'   get the cProjectBrowserRect of stack "revPreferences"\n'
    b'   if it is a rect then set the rect of me to it\n'
    b'   reColorStack\n')

PREFS_COLOUR_LABEL_OLD = (b'   set the label of me to "tempLabel"\n'
                          b'   set the label of me to %bpColor\n')
PREFS_COLOUR_LABEL_NEW = b'   set the label of me to colorToName(pColor)\n'
PREFS_RESET_INSPECTOR_OLD = (b'   lock screen\n'
                             b'   idePropertyInspectorXMLDeleteUserOrdering\n'
                             b'   send "idePropertyInspectorCacheDelete" to stack "idePropertyInspector"\n'
                             b'   unlock screen\n')
PREFS_RESET_INSPECTOR_NEW = (b'   if there is a stack "idePropertyInspector" then\n'
                             b'      send "idePropertyInspectorCacheDelete" to stack "idePropertyInspector"\n'
                             b'   end if\n')
PREFS_RESET_NEVER_OLD = (b'   set the hilite of  button "Never notify me of releases" of cd "Updates" to false\n'
                         b'   send "mouseUp" to  button "Never notify me of releases" of cd "Updates"\n')
PREFS_RESET_NEVER_NEW = b'   -- OXTB7: (no "Never notify me of releases" here)\n'

FILE_MENU_SHARE_OLD = (b'   put enableMenuItem("Share This Stack...", tIsUserTarget) & return after tFile\n'
                       b'   put "-" & return after tFile\n')
FILE_MENU_SHARE_NEW = b'   -- (Share This Stack... sent it to RevOnline, which has closed)\n'

VIEW_MENU_PICK_OLD = (
    b'      case "LiveCode UI Elements In Lists"\n'
    b'         lock screen\n'
    b'         set the hilite of button "show revolution stacks" of card "general" of stack "revPreferencesGUI" to not gREVShowStacks\n'
    b'         \n'
    b'         local tOpenStacks\n'
    b'         put the openStacks into tOpenStacks\n'
    b'         \n'
    b'         local tFrontStack\n'
    b'         put empty into tFrontStack\n'
    b'         repeat for each line tStack in tOpenStacks\n'
    b'            if tStack is not "revMenubar" and the mode of stack tStack is among the items of "1,2,3" then\n'
    b'               put tStack into tFrontStack\n'
    b'               exit repeat\n'
    b'            end if\n'
    b'         end repeat\n'
    b'         if tFrontStack is not empty then\n'
    b'            set the wholeMatches to true\n'
    b'            local tBringToFront\n'
    b'            if lineOffset(tFrontStack, tOpenStacks) < lineOffset("revApplicationOverview", tOpenStacks) then\n'
    b'               put true into tBringToFront\n'
    b'            end if\n'
    b'         end if\n'
    b'         send "revToggleShowStacks" to button "show revolution stacks" of card "general" of stack "revPreferencesGUI"\n'
    b'         \n'
    b'         // EJB\n')
VIEW_MENU_PICK_NEW = (
    b'      case "OXTB7 UI Elements in Lists"\n'
    b'      case "LiveCode UI Elements In Lists"\n'
    b'         lock screen\n'
    b'         set the hilite of button "show revolution stacks" of card "general" of stack "revPreferencesGUI" to not gREVShowStacks\n'
    b'         local tOpenStacks\n'
    b'         put the openStacks into tOpenStacks\n'
    b'         local tFrontStack\n'
    b'         put empty into tFrontStack\n'
    b'         repeat for each line tStack in tOpenStacks\n'
    b'            if tStack is not "revMenubar" and the mode of stack tStack is among the items of "1,2,3" then\n'
    b'               put tStack into tFrontStack\n'
    b'               exit repeat\n'
    b'            end if\n'
    b'         end repeat\n'
    b'         if tFrontStack is not empty then\n'
    b'            set the wholeMatches to true\n'
    b'            local tBringToFront\n'
    b'            if lineOffset(tFrontStack, tOpenStacks) < lineOffset("revApplicationOverview", tOpenStacks) then\n'
    b'               put true into tBringToFront\n'
    b'            end if\n'
    b'         end if\n'
    b'         send "revToggleShowStacks" to button "show revolution stacks" of card "general" of stack "revPreferencesGUI"\n'
)

# The Resource Center's preOpenStack has OXTB7's library give its Getting
# Started and User Guide pages their words (oxtbResourceCenterSetup), in
# the room of a comment
RESOURCE_CENTER_OPEN_OLD = (
    b'   # OK-2008-03-30 : Bug 7856 - Simplifed resource center prefs system and added lock messages \n'
    b'   # around these calls, as previously they resulted in resizeStack being called, which reset the resource\n'
    b"   # center's height and location to whatever it was saved with.\n")
RESOURCE_CENTER_OPEN_NEW = (
    b'   -- OXTB7: the words of its Getting Started and User Guide pages\n'
    b'   try\n'
    b'      dispatch "oxtbResourceCenterSetup" to stack "oxtbHelp"\n'
    b'   end try\n')

# The Dictionary's preOpenStack ends by asking OXTB7's library for its
# look in a dark IDE (oxtbDictionarySetup), in the room of a comment
DICTIONARY_OPEN_OLD = (
    b'   # OK-2008-06-12 : Changed for better abstraction - best that only the Search group knows '
    b'about its controls and updates them.\n'
    b'   send "initialize" to group "Search"\n')
DICTIONARY_OPEN_NEW = (
    b'   send "initialize" to group "Search"\n'
    b'   try\n'
    b'      dispatch "oxtbDictionarySetup" to stack "oxtbHelp"\n'
    b'   end try\n')

# stack file (relative to Toolset) -> [(old, new, count)]
# the answer when a stack being closed has unsaved changes or open
# windows, in the menu bar, the Application Browser and the Project Browser
REMOVE = (b'"Before Revolution can remove this stack from memory please:"',
          b'"Before OXTB7 can remove this stack from memory please:"')


# the Object Library's notes on the pictures of its scripted controls
OBJECT_NOTE = (b'Note that this control requires the "Revolution Icons" image library to be tranferred to your '
               b'stack using Distribution Builder when you are preparing your stack for distribution.')
OBJECT_COPIED = (b'Its pictures are in the "Standard Images" library. When you build a standalone application, '
                 b'OXTB7 copies them into it for you.')
OBJECT_KEEP = (b'Its pictures are in the "Standard Images" library. A standalone gets only those its button is '
               b'set to when it is built: put the others in your stack, with the same ids.')


# the Book Library sample's words on SQL
SAMPLE_SQL_OLD = ('You do need some knowlege of SQL to work with databases within LiveCode but if you are not '
                  'experienced with SQL there are lots of great resources available.')
SAMPLE_SQL_NEW = ('You do need some knowledge of SQL to work with databases in OXTB7, but if you are not '
                  'experienced with SQL there are lots of great resources available.')


# Navigator's notes, the parts of a paragraph that stay as he wrote them
NAV_GET_SCRIPTS = (b'Get Scripts -- If a script window is open, captures the script from it, bookmarks the object '
                   b'the script is for, and stores the script-in-progress. Reverts the script to the last saved, '
                   b'and closes the script window.  Captured script objects are automatically bookmarked. Re-edit '
                   b'to restore the captured script. Hold down the option key to get all open script windows. ')
NAV_EDIT_PROPERTIES = (b'Edit Properties -- Opens a new properties window for each of the selected objects. Windows '
                       b'are arranged, and locked to the objects they are opened for. NOTE: this will work even for '
                       b'controls that are not currently displayed. You can examine the properties for a control in '
                       b'any stack by selecting the stack on the stack menu, selecting the control you want, and '
                       b'selecting Edit Properties. ')
NAV_EDIT_PROPERTIES_2 = NAV_EDIT_PROPERTIES.replace(b'selected objects. Windows are arranged, and locked to the '
                                                    b'objects', b'selected object(s). Windows are arranged, and '
                                                    b'locked to the object')
NAV_TOOLS = (b"You can always Navigator's tools: the Properties contextual menu, the Custom Properties contextual "
             b"menu, and the Set command in the Command Panel, to change any object's properties.")
NAV_DO = (b'DO -- runs the code in the Command field against each of the selected objects. This is extremely '
          b'flexible. All looping and references are taken care of for you.')
NAV_KNOWN = (b"-- KNOWN ISSUE -- Script capture only works in %s, and  only works reliably if you are using the "
             b"default view of scripts -- not single-handler view. I put in some code to try to switch to the "
             b"default view, and it doesn't always succeed. In addition, sometimes the script doesn't seem to "
             b"revert properly, so the current script gets applied as well as bookmarked (I've seen this even "
             b"when the script contains errors.) Use at your own risk, your mileage may vary, etc. If you need "
             b"this to work in 1.1.1, let me know. Also if you have any suggestions to make this work more "
             b"reliably. ")

PATCHES = {
    '../Resources/Start Center/samples/sample_4/balloon.livecode': [
        # the Balloon Game sample's scripts, as its readers see them
        same_line(b'## The mouseUp messgae is sent by LiveCode when the user clicks and releases on a control\n',
                  b'## The mouseUp message is sent by OXTB7 when the user clicks and releases on a control\n', 2),
    ],
    '../Resources/Start Center/samples/sample_1/Balls.livecode': [
        # the identifier a sample built for iOS is given: RunRev's, as
        # the Standalone Settings showed it; one of the same length
        same(b'com.runrev.balls', b'com.sample.balls'),
    ],
    '../Resources/Start Center/samples/sample_3/mobileTemplate.livecode': [
        same(b'com.runrev.cloud_academy', b'com.sample.cloud_academy', 2),
    ],
    '../Resources/Start Center/samples/sample_2/BookLibrary.livecode': [
        # the Book Library sample keeps its database in the documents
        # folder, and used a temporary one only when there was no
        # documents path at all; with a path but no folder (a Linux home
        # without ~/Documents) SQLite could not make the file, and
        # preOpenStack stopped on "invalid connection id" before the
        # sample opened
        same_line(b'   #check specialFolderPath("documents") is not empty\n'
                  b'   if specialFolderPath("documents") is not empty then      \n',
                  b'   # documents, if there is that folder\n'
                  b'   if there is a folder specialFolderPath("documents") then\n'),
        # its introduction, and the copy of it the Inspector's table keeps
        same_utf16(SAMPLE_SQL_OLD, SAMPLE_SQL_NEW),
        same(SAMPLE_SQL_OLD.encode('ascii'), SAMPLE_SQL_NEW.encode('ascii')),
    ],
    '../Resources/Object Libraries/revObjectLibrary.rev': [
        # the Object Library's note under each of its 15 scripted controls,
        # which said to transfer the "Revolution Icons" library to your
        # stack with the Distribution Builder (names of 2004). Every
        # picture they use is in Standard Images (revGeneralIcons). The
        # standalone builder copies the pictures a stack's buttons are set
        # to (icon, disabledIcon, hilitedIcon, visitedIcon and armedIcon:
        # revEnumerateIcons and revCopyIcons in revsaveasstandalone), and
        # not one a script switches to from a custom property. So:
        # - the resizers, the flippers and the hierarchical field widget
        #   use only their icon and hiliteIcon, which the builder copies
        #   (the Windows resizer's cursor was taken out in 2008, bug 6340);
        # - the little arrows, the move widgets and the disclosure
        #   triangles switch to pictures their custom properties name,
        #   which a standalone has only if the stack holds them
        same(b'set on the stack.\n\n' + OBJECT_NOTE, b'set on the stack.\n\n' + OBJECT_COPIED),
        same(b'set on the button.\n\nNote that this control requires the "Revolution Icons" image library and '
             b'the "Revolution Cursors" image library to be tranferred to your stack using Distribution Builder '
             b'when you are preparing your stack for distribution.',
             b'set on the button.\n\n' + OBJECT_COPIED),
        same(b'the hiliteIcon of the button.\n\n' + OBJECT_NOTE,
             b'the hiliteIcon of the button.\n\n' + OBJECT_COPIED, 5),
        same(b'for a disabled appearance.\n\n' + OBJECT_NOTE,
             b'for a disabled appearance.\n\n' + OBJECT_KEEP, 2),
        same(b'cMoveRightIcon\n\n' + OBJECT_NOTE, b'cMoveRightIcon\n\n' + OBJECT_KEEP),
        same(b'cMoveDownIcon\n\n' + OBJECT_NOTE, b'cMoveDownIcon\n\n' + OBJECT_KEEP),
        same(b'cDisclosedDisabledIcon\n\n' + OBJECT_NOTE, b'cDisclosedDisabledIcon\n\n' + OBJECT_KEEP, 4),
    ],
    '../Plugins/revexample.rev': [
        # Development > Plugins > revExample, the sample plugin: its Help
        # card's words, its label for the engine's own message (Transcript
        # was Revolution's name for the language), and the start message
        # it keeps
        same(b'This stack demonstrates some of the messages that Revolution plugins receive.',
             b'This stack demonstrates some of the messages that OXTB7 plugins receive.'),
        same(b'For example, whenever you select a new control Revolution sends "revSelectedObjectChanged" to the plugin.',
             b'For example, whenever you select a new control OXTB7 sends "revSelectedObjectChanged" to the plugin.'),
        same(b'If you have any further questions email <use-revolution@lists.runrev.com>.',
             b'If you have any further questions, ask at https://www.openxtalk.org/forum/'),
        same(b'Transcript message', b'xTalk message'),
        same_line(b'This stack demonstrates the Revolution plugins.  Contine work as normal and watch this stack receive '
                  b'various environment messages. For example, whenever you select a different object, a message is sent.\n',
                  b'This stack demonstrates OXTB7 plugins.  Continue work as normal and watch this stack receive '
                  b'various environment messages. For example, whenever you select a different object, a message is sent.\n'),
    ],
    '../Plugins/Navigator.rev': [
        # Development > Plugins > Navigator, Geoff Canyon's of 2003: its
        # About card's notes (field "aboutBody"), a paragraph each, name
        # OXTB7 or the 2.0 IDE (whose script window Get Scripts read) where
        # they named Revolution, with MetaCard beside it as before. His
        # name, his site and his dated notes ("If you need this to work in
        # 1.1.1") are kept. The DO command's note that it needs a licensed
        # copy, not the Starter Kit, is gone, as neither is OXTB7's. A
        # paragraph's styles are kept by where they start and end, so a
        # change made before a bold word keeps its length ("OXTB7 (or
        # MetaCard)" for "Revolution/MetaCard"), and only one after the
        # last is padded (tests/ide/navigator-notes.livecodescript). The
        # script that answers "version 2.0 or newer of Revolution" runs
        # only on an engine older than 2.5, and is kept, as every script is.
        same(b' -- Navigator displays lists of Revolution objects: stacks, cards, groups, and controls. ',
             b' -- Navigator displays lists of OXTB7 objects: stacks, cards, groups, and controls. '),
        same(NAV_GET_SCRIPTS + b'This feature works only with Revolution 2.0. See the issue below.',
             NAV_GET_SCRIPTS + b'This feature works only in the old 2.0 IDE.  See the issue below.'),
        same(NAV_EDIT_PROPERTIES + b'This feature works only with Revolution.',
             NAV_EDIT_PROPERTIES + b'This feature works only with OXTB7.'),
        same(NAV_EDIT_PROPERTIES_2 + b'This feature works only with Revolution.',
             NAV_EDIT_PROPERTIES_2 + b'This feature works only with OXTB7.'),
        same(b'Show Properties -- Opens one property window for all the selected objects. In Revolution, only '
             b'properties all the objects have in common are active. In MetaCard, if more than one control is '
             b'selected the alignment palette will be displayed.',
             b'Show Properties -- Opens one property window for all the selected objects. In OXTB7, only '
             b'properties all the objects have in common are active. In MetaCard, if more than one control is '
             b'selected the alignment palette will be displayed.'),
        same(b'NOTE: this works on the selected controls in the Revolution/MetaCard environment -- you can only '
             b'use the Show Properties command for controls in "this card" of the topStack. In Revolution, you '
             b'can use Edit Properties to edit the properties for controls that are not currently displayed. '
             + NAV_TOOLS,
             b'NOTE: this works on the selected controls in the OXTB7 (or MetaCard) environment -- you can only '
             b'use the Show Properties command for controls in "this card" of the topStack. In OXTB7, you '
             b'can use Edit Properties to edit the properties for controls that are not currently displayed. '
             + NAV_TOOLS),
        same(b'Show Properties -- Opens one properties window for all selected object(s). Only properties all '
             b'the objects have in common are active. NOTE: this works on the selected controls in the '
             b'Revolution/MetaCard environment -- you can only use the Show Properties command for controls '
             b'in "this card" of the topStack.',
             b'Show Properties -- Opens one properties window for all selected object(s). Only properties all '
             b'the objects have in common are active. NOTE: this works on the selected controls in the '
             b'OXTB7 (or MetaCard) environment -- you can only use the Show Properties command for controls '
             b'in "this card" of the topStack.'),
        same(b'The menu is alphabetized by default; you can display the menu in the order returned by '
             b'Revolution/MetaCard by holding down the Shift key while clicking the menu.',
             b'The menu is alphabetized by default; you can display the menu in the order returned by '
             b'OXTB7 (or MetaCard) by holding down the Shift key while clicking the menu.'),
        same(NAV_DO + b' This command is only available when using a licensed copy of Revolution -- it '
             b"won't work in the Starter Kit.",
             NAV_DO),
        same(NAV_KNOWN % b'Revolution 2.0', NAV_KNOWN % b'the 2.0 IDE'),
        same(b"-- POSSIBLE ISSUE -- Show Properties doesn't perform the same checks the Revolution development "
             b'environment does before sending the command to open a properties palette. This might lead to '
             b"problems, or maybe it won't...",
             b"-- POSSIBLE ISSUE -- Show Properties doesn't perform the same checks the OXTB7 IDE "
             b'does before sending the command to open a properties palette. This might lead to '
             b"problems, or maybe it won't..."),
        same(b'If it helps you develop in Revolution or MetaCard, please go to www.inspiredlogic.com and '
             b'purchase this copy.',
             b'If it helps you develop in OXTB7 or with MetaCard, please go to www.inspiredlogic.com and '
             b'purchase this copy.'),
    ],
    'palettes/revimagelibrary.rev': [
        # the Object Library's description field as it was saved: the Mac
        # Style Stack Resizer's words, shown until a control is chosen
        same(OBJECT_NOTE, OBJECT_COPIED),
    ],
    'palettes/revdocumentationlibrary.rev': [
        # the Dictionary's headings and syntax while the IDE is dark: OXT
        # Lite 7 drew LiveCode's #606060 as #808080 on the dark pane (3.6
        # to 1), and now as #B0B0B0 (6.5 to 1); on a light one #606060, as
        # before
        (b'      put "#808080" into tColor\n', b'      put "#B0B0B0" into tColor\n', 1),
    ],
    'palettes/revpalette.rev': [
        # words of the Inspector's answers: an id reserved by the IDE, a
        # stack name beginning with "rev", and the file types of a
        # Windows file dialog (the IDE reads .rev stacks as before)
        same(b'" by Revolution."', b'" by OXTB7."'),
        same(b'"Using rev in the first three characters of a stack name is reserved for use by the '
             b'Revolution  development environment and advanced users creating Plug-ins. If you use '
             b'these characters, your stack may not behave as expected."',
             b'"Using rev in the first three characters of a stack name is reserved for use by the '
             b'OXTB7 development environment and advanced users creating Plug-ins. If you use '
             b'these characters, your stack may not behave as expected."'),
        same(b'put "Revolution Stacks" & cr', b'put "OXTB7 Stacks" & cr'),
        # the Blending pane's preview, put back each time the pane opens
        # from a custom property that holds Revolution's logo; the image
        # "OXTB7 Logo Large 64px.png" next to it holds OXTB7's icon
        (b'  put the cREVImageData of image "Preview 2" into image "Preview 2"\n',
         lines(b'  put the cREVImageData of image "Preview 2" into image "Preview 2"\n',
               b'  put the text of img id 46182 into img "Preview 2"\n'), 1),
        (b'\x19Revolution Logo Large.png\x01', b'\x19OXTB7 Logo Large 64px.png\x01', 2),
    ],
    'palettes/revscripteditor.rev': [
        # the words over the list of handlers to start debugging with: its
        # field's text, and the custom property it is put back from
        same(b'Please choose the handler that Revolution should invoke to start debugging this script. ',
             b'Please choose the handler that OXTB7 should run to start debugging this script.', 2),
        # the Script Editor's Help menu: About OXTB7, as built, saved and
        # answered
        (b'          "About LiveCode" into tText\n   \n', b'          "About OXTB7" into tText\n      \n', 1),
        (b'User Guide\nAbout LiveCode\n', b'User Guide\nAbout OXTB7   \n', 1),
    ],
    'palettes/revapplicationoverview.rev': [
        # the answer when a stack being closed from the list has unsaved
        # changes or open windows (the same in the menu bar and the
        # Project Browser)
        same(*REMOVE),
        # the saved tooltips of two of its lists (each set as the pointer
        # moves over them): a path of LiveCode's own machine
        (b'stack "C:/Projects/LiveCode/IDE Overhaul into 554/', b'stack "C:/Projects/OXTB7IDE/IDE Overhaul into 554/', 2),
    ],
    'palettes/ideProjectBrowser.livecode': [
        same(*REMOVE),
    ],
    'palettes/revProjectBrowser.livecode': [
        same(*REMOVE),
        (b'   set the rect of me to the cProjectBrowserRect of stack "revPreferences"\n   \n'
         b'   ## If the Project Browser is off screen the replace it\n', PROJECT_BROWSER_RECT, 1),
    ],
    'palettes/revmenubar.rev': [
        same(*REMOVE),
        (b'put "OXTL7" into tTitle', b'put "OXTB7" into tTitle', 1),
        # the toolbar's Dictionary button
        (b'Launch LiveCode Dictionary', b'Opens the OXTB7 Dictionary', 1),
        # View > OXTB7 UI Elements in Lists (the IDE's own windows in the
        # Application Browser's and other lists): the menu as built, its
        # saved text, and its menuPick, which still takes LiveCode's name
        (b'put toggleMenuItem("LiveCode UI Elements in Lists", gREVShowStacks)',
         b'put toggleMenuItem("OXTB7 UI Elements in Lists",    gREVShowStacks)', 1),
        (b'!cLiveCode UI Elements in Lists\n', b'!cOXTB7 UI Elements in Lists   \n', 1),
        (VIEW_MENU_PICK_OLD, lines(VIEW_MENU_PICK_OLD, VIEW_MENU_PICK_NEW), 1),
        # the toolbar's Tutorials button (hidden in OXTB7's toolbar):
        # LiveCode's lessons portal, which is gone
        (b'launch url "http://lessons.runrev.com"', b'launch url "https://www.openxtalk.org"', 1),
        # File > Share This Stack... sent the stack to RevOnline, which has
        # closed (LiveCode took the item out too, bug 17176): the menu as
        # built, and its saved text, which also listed the recent files of
        # the machine OXT Lite was saved on. The menu is built on each
        # click, so the saved text is only what a stack reading it sees;
        # its padding goes at the end of a label. The menuPick case is
        # left: nothing reaches it.
        (FILE_MENU_SHARE_OLD, lines(FILE_MENU_SHARE_OLD, FILE_MENU_SHARE_NEW), 1),
        same_label(b'(&Revert to Saved...\n-\n(Share This Stack...\n-\n', b'(&Revert to Saved...', b'\n-\n'),
        same_label(b'Open Recent File\n\ttoolicons.oxtstack\n\tUntitled 1.livecode\n\tmacRemover.livecode\n'
                   b'\tVideo-test-play.livecode\n\tMQTT.oxtstack\n', b'Open Recent File\n\t(None Found', b'\n'),
    ],
    'palettes/revplugineditor.rev': [
        # Development > Plugins > Plugin Settings: when a plugin opens, and
        # the tooltips of that and of the list of messages sent to it
        same(b'LiveCode starts up', b'OXTB7 starts up'),
        same(b'LiveCode quits', b'OXTB7 quits'),
        same(b'The plugin window will open automatically when LiveCode\n opens',
             b'The plugin window will open automatically when OXTB7\n opens'),
        same(b'Click a message name to send it to the plugin whenever Revolution receives the corresponding system message',
             b'Click a message name to send it to the plugin whenever OXTB7 receives the corresponding system message'),
    ],
    'palettes/revstartcenter.livecode': [
        # the video card's play button (never shown: the Start Center opens
        # on its menu card) had a stray quote, so its script did not compile
        (b'      updatePlayerSliderLocation"\n', b'      updatePlayerSliderLocation \n', 1),
    ],
    'palettes/revdictionary.rev': [
        # its saved title is "the IDE Dictionary"; setStackTheme is a
        # handler no library has, called in a try
        (b'   try\n      setStackTheme "revDictionary"\n   end try\n',
         lines(b'   try\n      setStackTheme "revDictionary"\n   end try\n',
               b'   set the title of me to "OXTB7 Dictionary"\n'), 1),
        # (followed by "end preOpenStack", so the dispatch is its last line)
        (DICTIONARY_OPEN_OLD + b'end preOpenStack',
         lines(DICTIONARY_OPEN_OLD, DICTIONARY_OPEN_NEW) + b'end preOpenStack', 1),
        # LiveCode's user notes were kept on RunRev's servers, which are
        # gone: each entry shown asked them for its notes. The entry's
        # notes viewer (its two content groups, Index and Entry Viewer) is
        # hidden in place of being updated; oxtbDictionarySetup hides it
        # as the Dictionary opens
        (b'   send "update" to group "Comment Viewer" of me\n',
         lines(b'   send "update" to group "Comment Viewer" of me\n',
               b'   hide group "Comment Viewer" of me\n'), 2),
        (b'   send "refresh" to group "Comment Viewer" of me\n',
         lines(b'   send "refresh" to group "Comment Viewer" of me\n',
               b'   hide group "Comment Viewer" of me\n'), 2),
    ],
    'palettes/revresourcecenter.rev': [
        # the sample "Detecting whether the system is OS X" answers
        # "OXTB7 is running on an OS X system" (the script it runs; the
        # copy of its script kept for the old Script Editor is left alone)
        same(b'answer "Revolution" && myAnswer', b'answer "OXTB7" && myAnswer'),
        # its saved title is "LiveCode Resource Center"; it was set to
        # itself to show (bug 7851)
        (b'   # OK-2009-03-27: Bug 7851.\n   set the title of me to the title of me\n',
         lines(b'   # OK-2009-03-27: Bug 7851.\n   set the title of me to the title of me\n',
               b'   # Bug 7851\n   set the title of me to "OXTB7 Resource Center"\n'), 1),
        # updateHeaderFooter put the footer where the title belongs, at the
        # top right, and left the title where the stack was saved (cut off
        # by the window's right edge until the window was resized)
        (b'set the topRight of image "footer" of group id 2127 to the width of this stack- 10, 0',
         b'set the topRight of image "topTitle" of group id 2127 to the width of this stack-10,0', 1),
        # the sample "Rounding a number up to a ceiling" writes a function
        # named ceiling, which the 7 engine has built in, so its example
        # button's script did not compile and the button did nothing: its
        # function is roundUp, in the script, the text shown and the
        # script copied
        (b'put ceiling(it) into field "Total Price"', b'put roundUp(it) into field "Total Price"', 1),
        (b'if ceiling(field "Incident")', b'if roundUp(field "Incident")', 1),
        (b'function ceiling theNumber', b'function roundUp theNumber', 2),
        (b'end ceiling', b'end roundUp', 2),
        (b'answer ceiling(field "Example Number")', b'answer roundUp(field "Example Number")', 1),
        (b'</font> ceiling(field &quot;Example', b'</font> roundUp(field &quot;Example', 1),
        (b'</font> ceiling theNumber</p>', b'</font> roundUp theNumber</p>', 1),
        (b'</font> ceiling</p>', b'</font> roundUp</p>', 1),
        (b'prevHandler\x08\x00\x07ceiling', b'prevHandler\x08\x00\x07roundUp', 1),
        (b'handlerList\x08\x00\x0fmouseUp\nceiling', b'handlerList\x08\x00\x0fmouseUp\nroundUp', 1),
        (RESOURCE_CENTER_OPEN_OLD + b'   lock messages\n   local tWidth\n',
         lines(RESOURCE_CENTER_OPEN_OLD, RESOURCE_CENTER_OPEN_NEW) + b'   lock messages\n   local tWidth\n', 1),
        # Getting Started's link (its words, its address, and its picture's
        # script): LiveCode's lessons portal, which is gone
        (b'http://lessons.runrev.com', b'https://www.openxtalk.org', 4),
    ],
    'palettes/revpreferencesgui.rev': [
        # General: the crash report style applies to every Windows, not
        # only XP (its right-aligned label, and the copy it is put back
        # from); Files & Memory: macOS's name as it is written now
        same_right(b'Crash reporting on Windows XP:', b'Crash reporting on Windows:', 2),
        # Compatibility: Revolution 2.8.1's database drivers are not
        # downloaded (the installer was a stack fetched from OXT Lite 7's
        # address and run): its address is gone, and its words (the
        # field's and the custom property the pane puts back) say why
        same(b'  return "https://www.openxtalk.net/OXTL7-updates/LegacyDriverInstaller.rev"',
             b'  return empty -- OXTB7: none to download'),
        same(b'The Database library and drivers were changed in version 2.9. This may have caused problems '
             b'with some applications. Click the download button to obtain and use the legacy drivers from '
             b'version 2.8.1.',
             b'The Database library and drivers were changed in version 2.9. The older ones, from version '
             b'2.8.1, are not offered for download: they only work in old 32-bit versions.', 2),
        (b'saving files on MacOS', b'saving files on macOS', 1),
        # its labels, tooltips and messages: OXTB7 where OXT Lite 7 said
        # OXTL and LiveCode said Revolution (each string padded with
        # spaces at its end, or a line with one space less of indent)
        same(b"Display and manipulate OXTL's own windows in Application Overview and other lists",
             b"Display and manipulate OXTB7's windows in the Application Browser and other lists"),
        same(b"Command-Control-Shift-click to display contextual menus in OXTL's own windows",
             b"Command-Control-Shift-click to display contextual menus in OXTB7's windows"),
        same(b"Script keypress also works in OXTL's own windows", b"Script keypress also works in OXTB7's windows"),
        (b'Contextual menus work in oxtl7 windows', b'Contextual menus work in OXTB7 windows', 1),
        same(b'OXTL UI elements appear in lists of stacks', b'OXTB7 UI elements appear in stack lists'),
        same(b'In OXTL UI windows', b"In OXTB7's windows"),
        same(b'Name of OXTL property', b'OXTB7 property name'),
        (b'    answer warning "OXTL must be restarted to complete this change."',
         b'   answer warning "OXTB7 must be restarted to complete this change."', 1),
        (b'    statusSet "Restart OXTL to complete change"', b'   statusSet "Restart OXTB7 to complete change"', 1),
        same(b'In order to deploy to iOS, OXTL needs to know the location of your iOS development SDKs.',
             b'To deploy to iOS, OXTB7 needs to know the location of your iOS development SDKs.', 2),
        same(b'In order to deploy to Android, OXTL needs to know the location of your Android development SDK.',
             b'To deploy to Android, OXTB7 needs to know the location of your Android development SDK.', 2),
        # Load QuickTime on start-up's tooltip
        (b'Revolution will try to load QuickTime on startup.', b'OXTB7 will try to load QuickTime on startup.     ', 1),
        # (a script's line: the spaces go after the closing quote)
        same(b'Some settings have changed which require Revolution to be restarted"',
             b'Some settings have changed which require OXTB7 to be restarted"'),
        same(b'stacks that have been saved out in legacy format using Save As in the Revolution IDE',
             b'stacks that have been saved out in legacy format using Save As in the OXTB7 IDE'),
        same(b'will not take effect until Revolution has been restarted.', b'will not take effect until OXTB7 has been restarted.'),
        # words cut off by the window's edge or their field on Linux, whose
        # font is wider than the Mac's the panes were laid out with
        same(b'Preserve stack file version on stacks saved in legacy format',
             b'Keep the file version of stacks saved in a legacy format'),
        same(b'Use the following sizes when creating a new object:', b'Sizes of new objects:'),
        same(b'Progress bar (MacOS):', b'Progress bar (Mac):'),
        same(b'Scrollbar (MacOS):', b'Scrollbar (Mac):'),
        same_right(b'Documentation Hypertext:', b'Links in docs:'),
        same(b'Handler List:', b'Handlers:', 2),
        same(b'Colorization:', b'Colors:', 2),
        # (and "contols")
        same(b'Sort order for contols in the Project Browser', b'Sort order of controls in the Project Browser', 2),
        # The Script Editor pane's two colour menus showed their own names
        # ("Background Colo", "bug Background Col", cut by the button) on a
        # first start, and an RGB triplet once a colour was chosen: their
        # cColor set the label to the colour, not its name in the menu,
        # which their colorToName gives
        (PREFS_COLOUR_LABEL_OLD % b'', lines(PREFS_COLOUR_LABEL_OLD % b'', PREFS_COLOUR_LABEL_NEW), 1),
        (PREFS_COLOUR_LABEL_OLD % b' ', lines(PREFS_COLOUR_LABEL_OLD % b' ', PREFS_COLOUR_LABEL_NEW), 1),
        # Reset All Preferences to Defaults stopped on an error after it
        # made the new preferences, so the IDE did not take them until it
        # was restarted, and an error showed: it asked LiveCode's newer
        # Inspector (idePropertyInspector, not in this IDE) to forget its
        # orderings, then set a button "Never notify me of releases" that
        # the Updates pane does not have, and the grid size in a field
        # that is on the Appearance pane, not the General one
        (PREFS_RESET_INSPECTOR_OLD, lines(PREFS_RESET_INSPECTOR_OLD, PREFS_RESET_INSPECTOR_NEW), 1),
        (PREFS_RESET_NEVER_OLD, lines(PREFS_RESET_NEVER_OLD, PREFS_RESET_NEVER_NEW), 1),
        same(b'put 2 into field "gridSize" of card "general" of me', b'put 2 into fld "gridSize" of cd "Appearance" of me'),
        # "OXTB7 UI elements appear in stack lists", and View > OXTB7 UI
        # Elements in Lists, which clicks it: an error, before the lists
        # were told. revIDEMessageSend is LiveCode 8's; this IDE's message
        # library has ideShowUIElements, which the View menu calls after
        (b'  revIDEMessageSend "idePreferenceChanged:cShowRevolutionStacks"\n',
         lines(b'  revIDEMessageSend "idePreferenceChanged:cShowRevolutionStacks"\n',
               b'  dispatch "ideShowUIElements"\n'), 1),
        # "Property labels are:", Description of option or OXTB7 property
        # name: an error, after the Inspector was told, from LiveCode 8's
        # Inspector's handler, which this IDE has not
        (b'  ideCorePropertyInspectorRefreshPropertyLabels\n',
         lines(b'  ideCorePropertyInspectorRefreshPropertyLabels\n', b'  -- (LiveCode 8 Inspector)\n'), 1),
    ],
    'palettes/revstandalonesettings.rev': [
        # the answer to an Android identifier that is not one: its example
        # was RunRev's (com.runrev.app_1), and "separated" was misspelled
        same(b"The identifier can contain any number of items seperated by a '.' character. Each item must "
             b"only contain letters 'a-z', numbers '0-9' and the following special characters '_'. No item "
             b"can be numerical only. For example com.runrev.app_1 is valid while com.runrev.app.1 is invalid.",
             b"The identifier can have any number of items separated by a '.' character. Each item must "
             b"only contain letters 'a-z', numbers '0-9' and the following special characters '_'. No item "
             b"can be numerical only. For example com.example.app_1 is valid while com.example.app.1 is invalid.",
             3),
        # tooltips and words of the Standalone Settings
        (b'\x00\x19Revolution paint brushes.', b'\x00\x19OXTB7 paint brushes.     ', 1),
        (b'\x00+Revolution print and page set dialog stacks', b'\x00+OXTB7 print and page setup dialog stacks   ', 1),
        (b'Enter the information and have Revolution write the PLIST file for you',
         b'  Enter the information and have OXTB7 write the PLIST file for you   ', 1),
        (b'the LiveCode Haiku standalone needs:', b'the OXTB7 Haiku standalone needs:   ', 2),
        # the Android pane's "Custom URL Scheme" label: right-aligned in a
        # field that starts 2 pixels before the window, so Linux's wider
        # font cut its "C" off at the window's edge. "URL Scheme" is what
        # Android and iOS call it, and fits (its field's text, after the
        # field's revUniqueID; the input field of that name, and the script
        # that fills it, are left alone)
        (b'\x0c\x00\x11Custom URL Scheme', b'\x0c\x00\x11       URL Scheme', 1),
        # the window's title names the pane by its tab's label, not its
        # name: "Linux" and "macOS" (the front script's
        # oxtbStandaloneNames), where it said "Unix" and "OS X"
        same_line(b'& " - "&(the short name of the target)\n', b'& " - "&(the label of the target)\n'),
        same_line(b'&" - "&the short name of the current card of stack "revStandaloneSettings"\n',
                  b'&" - "&the label of btn (the short name of this cd of me) of me\n'),
    ],
    'palettes/revmenumanager.rev': [
        # the Menu Builder's answers when the item before Quit, Preferences
        # or About is not a divider (a standalone removes that divider on
        # macOS, where the item moves to the application menu)
        same(b'"As the Quit menu item is moved to the Application menu on Mac OS X, Revolution expects '
             b'this menu item to be a divider, and removes it on Mac OS X.  Are you sure you don\'t '
             b'want a divider here?"',
             b'"As the Quit menu item is moved to the Application menu on macOS, OXTB7 expects '
             b'this menu item to be a divider, and removes it on macOS. Are you sure you don\'t '
             b'want a divider here?"'),
        same(b'"As the Preferences menu item is moved to the Application menu on Mac OS X, Revolution expects '
             b'this menu item to be a divider, and removes it on Mac OS X.  Are you sure you don\'t '
             b'want a divider here?"',
             b'"As the Preferences menu item is moved to the Application menu on macOS, OXTB7 expects '
             b'this menu item to be a divider, and removes it on macOS. Are you sure you don\'t '
             b'want a divider here?"'),
        same(b'"As the About menu item is moved to a different menu on Mac OS, Revolution expects '
             b'this menu item to be a divider, and removes it on Mac OS.  Are you sure you don\'t '
             b'want a divider here?"',
             b'"As the About menu item is moved to a different menu on macOS, OXTB7 expects '
             b'this menu item to be a divider, and removes it on macOS. Are you sure you don\'t '
             b'want a divider here?"'),
    ],
    'palettes/revmessagebox.rev': [
        # the labels of the check boxes that show the IDE's own globals,
        # pending messages, front scripts and back scripts, in words as
        # long as Revolution's, so no spaces follow them (their names,
        # which scripts use, are left alone)
        (b'\x1cShow Revolution UI Variables', b'\x1cShow the IDE\'s own Variables', 1),
        (b'\x1bShow Revolution UI Messages', b'\x1bShow the IDE\'s own Messages', 1),
        (b'\x20Show Revolution UI Front Scripts', b'\x20Show the IDE\'s own Front Scripts', 1),
        (b'\x1fShow Revolution UI Back Scripts', b'\x1fShow the IDE\'s own Back Scripts', 1),
    ],
    'palettes/revsearchengine.rev': [
        # what the help's web references say when a new build has changed
        # them
        same(b'"<p><b>New Revolution build"', b'"<p><b>New OXTB7 build"'),
    ],
    'palettes/revsearch.rev': [
        # Find and Replace's answers when there is no stack it may search:
        # the View menu's item has been "OXTB7 UI Elements in Lists"
        same(b'"There are no open user stacks. Please open a stack or, to enable searching of Revolution '
             b'UI stacks instead, select \'Revolution UI Stacks in Lists\' from the View menu."',
             b'"There are no open user stacks. Please open a stack or, to search the IDE\'s own '
             b'stacks instead, choose \'OXTB7 UI Elements in Lists\' from the View menu."'),
        same(b'"The stack you have specified is not open or is a Revolution UI stack. To search a '
             b'Revolution UI stack you must first select \'Revolution UI Stacks in Lists\' from the View menu."',
             b'"The stack you have specified is not open or is one of the IDE\'s own stacks. To search '
             b'one of those, first choose \'OXTB7 UI Elements in Lists\' from the View menu."'),
    ],
    'palettes/revabout.rev': [
        # the credits field's saved text (loadText replaces it from about.txt
        # when the box opens); the image's saved file path is left alone
        (b'<p>oxtl7</p>', b'<p>OXTB7</p>', 1),
        (b'<p>oxtl7 is the open', b'<p>OXTB7 is the open', 1),
        (b'\x05oxtl7\r', b'\x05OXTB7\r', 1),
        (b'Uoxtl7 is the open', b'UOXTB7 is the open', 1),
        (b'professionals, oxtl7 is', b'professionals, OXTB7 is', 2),
        (b'<p>oxtl7 lets you', b'<p>OXTB7 lets you', 1),
        (b'\x0foxtl7 lets you', b'\x0fOXTB7 lets you', 1),
        (b'on which oxtl7 is based', b'on which OXTB7 is based', 2),
    ],
    'home.rev': [
        # the answers when the screen is too small or has too few colours
        same(b'"Revolution requires a 1024x768 display for editing (but not playback). If you continue, '
             b'you may not be able to use all of the editing tools."',
             b'"OXTB7 requires a 1024x768 display for editing (but not playback). If you continue, '
             b'you may not be able to use all of the editing tools."'),
        same(b'"Revolution requires a full-colour display."', b'"OXTB7 requires a full-colour display."'),
        # the preferences file, logs and crash reports
        (b'constant kProductName = "OXTL"', b'constant kProductName = "OXTB"', 1),
        # the older preferences file copied when there is none: OXT Lite 7's
        # oxtl7.rev in place of LiveCode 5's reventerprise.rev
        (b'put sPreferencesPath & "/reventerprise.rev" into tOldNewPreferencesStackFile',
         b'put sPreferencesPath & "/oxtl7.rev" into tOldNewPreferencesStackFile -- OXTL', 1),
        # the file associations dialog (its title, and its words, which
        # asked "Would you to make this association?")
        same(b'OXTL File Associations', b'Associate OXTB7 Files'),
        same(b'OXTL files (those with extension .oxtstack, .oxtscript, .livecode, .livecodescript and .rev) '
             b'are not currently associated with this version. Would you to make this association?',
             b'OXTB7 files (those with extension .oxtstack, .oxtscript, .livecode, .livecodescript and .rev) '
             b'are not associated with this version. Would you like to make this association?', 2),
        # Windows file associations: OXTB7's own classes, so associating
        # .oxtstack and .oxtscript with OXTB7 leaves OXT Lite 7's alone
        (b'OXTLStack', b'OXTBStack', 5),
        (b'OXTLScriptOnlyStack', b'OXTBScriptOnlyStack', 5),
    ],
}

# stack file -> [(file with the old handler, file with the new one)], in scripts/
REGIONS = {
    'home.rev': [('home-customization-path.old.txt', 'home-customization-path.new.txt')],
    'palettes/revmenubar.rev': [('menubar-size-toolbar.old.txt', 'menubar-size-toolbar.new.txt'),
                                ('menubar-help-build.old.txt', 'menubar-help-build.new.txt'),
                                ('menubar-help-pick.old.txt', 'menubar-help-pick.new.txt'),
                                ('menubar-button-widths.old.txt', 'menubar-button-widths.new.txt')],
    'palettes/revtools.rev': [('tools-preopen.old.txt', 'tools-preopen.new.txt')],
    'palettes/revscripteditor.rev': [('se-colorization-init.old.txt', 'se-colorization-init.new.txt'),
                                     ('se-colorization-schemes.old.txt', 'se-colorization-schemes.new.txt'),
                                     ('se-menubar-widths.old.txt', 'se-menubar-widths.new.txt'),
                                     ('se-docs-metrics.old.txt', 'se-docs-metrics.new.txt'),
                                     ('se-help-pick.old.txt', 'se-help-pick.new.txt')],
    'palettes/revpreferencesgui.rev': [('prefs-appearance.old.txt', 'prefs-appearance.new.txt'),
                                       ('prefs-updates-open.old.txt', 'prefs-updates-open.new.txt'),
                                       ('prefs-legacy-drivers.old.txt', 'prefs-legacy-drivers.new.txt')],
    'palettes/revabout.rev': [('about-preopen.old.txt', 'about-preopen.new.txt'),
                              ('about-open-card.old.txt', 'about-open-card.new.txt'),
                              ('about-hilite.old.txt', 'about-hilite.new.txt')],
    'palettes/revstartcenter.livecode': [('startcenter-preopen.old.txt', 'startcenter-preopen.new.txt'),
                                         ('startcenter-launch.old.txt', 'startcenter-launch.new.txt')],
    'palettes/revresourcecenter.rev': [('rc-action-update.old.txt', 'rc-action-update.new.txt'),
                                       ('rc-available.old.txt', 'rc-available.new.txt'),
                                       ('rc-launch.old.txt', 'rc-launch.new.txt'),
                                       ('rc-content-size.old.txt', 'rc-content-size.new.txt')],
    'palettes/revstandalonesettings.rev': [('settings-windows-hidpi.old.txt', 'settings-windows-hidpi.new.txt')],
    'palettes/reverrordisplay.rev': [('errordisplay-words.old.txt', 'errordisplay-words.new.txt'),
                                     ('errordisplay-line-colours.old.txt', 'errordisplay-line-colours.new.txt')],
    'palettes/revmessagewatcher.rev': [('watcher-type-field.old.txt', 'watcher-type-field.new.txt')],
    'palettes/revCore.livecode': [('core-edition-colour.old.txt', 'core-edition-colour.new.txt'),
                                  ('core-folder-path.old.txt', 'core-folder-path.new.txt')],
}


# stack file -> [(SHA-256 of a PNG in it, the PNG in png/ that replaces
# it, how many copies)]
PICTURES = {
    'palettes/revpalette.rev': [
        # Revolution's "RR" logo, 64 x 64: the Blending pane's two images
        # "Revolution Logo Large.png" and its "Preview 2"
        ('1d41b14fd66519c47d588f850a25d6115541fc51aac9c79b73c4b05ced148308', 'oxtb7-64.png', 3),
    ],
    'palettes/revgeneralicons.rev': [
        # OXT Lite 7's "OXT L7" icon: lc-32.png and lc-64.png (63 x 64),
        # the IDE's app icon (home.rev's revInternal__SetAppIcon 210096)
        ('f249e4c589093e97f2817f724a3d1e407e04f3138ab5ca6746a9dcde6ca6f5d4', 'oxtb7-32.png', 1),
        ('0dd0bc132d5454a98490c3c451104eb4b12d1e856996260cb4861d764cd77b1a', 'oxtb7-63x64.png', 1),
    ],
    'palettes/revicons.rev': [
        # the grey "x" in a circle of the Standalone Settings' Clear Icon,
        # Clear Splash, Clear Key and Clear Status Bar Icon buttons (image
        # 205493, "Screen shot 2010-11-29 at 17.06.20.png"): a screenshot
        # with a white square round its circle, which showed in a dark IDE
        # on its dark field. clear-12x16.png is the same circle and "x"
        # with what was round the circle (its white, and the edge of the
        # field it was taken from) made clear, its rim's grey shades turned
        # into the circle's grey, partly clear
        ('598ab9b6e7feeb7ad6103785ccbe18a3093462c2a4c6de7afe30662880186eef', 'clear-12x16.png', 1),
        # the window the Inspector's Geometry pane draws its diagram in
        # (image 202855, "winwindow1.png", the icon of its "Window"
        # button): Windows XP's blue frame, title bar and red close box,
        # which stood out in a dark IDE. geometry-window-220x167.png is a
        # flat grey frame and title bar with a light close mark, round the
        # same grey body in the same place, so the diagram's labels and
        # arrows on it read as before
        ('8f1db4dc7d0369e888110af49dea0356d714707facc1e5ebc251ba2bc45d41e4', 'geometry-window-220x167.png', 1),
    ],
}

PNG_SIGNATURE = b'\x89PNG\r\n\x1a\n'


def pngs(data):
    """each PNG in data, whole: from its signature to its IEND chunk's CRC"""
    start = data.find(PNG_SIGNATURE)
    while start >= 0:
        i = start + 8
        while i + 8 <= len(data):
            length, kind = struct.unpack('>I4s', data[i:i + 8])
            i += 12 + length
            if kind == b'IEND':
                yield data[start:i]
                break
        start = data.find(PNG_SIGNATURE, start + 8)


def pad_png(png, length):
    """png made length bytes long by a tEXt chunk, a Comment of spaces,
    just before its IEND chunk"""
    iend = png.rindex(b'\x00\x00\x00\x00IEND')
    size = length - len(png) - 12
    keyword = b'Comment\x00'
    if size < len(keyword):
        raise SystemExit('a PNG of %d bytes does not fit in %d' % (len(png), length))
    body = b'tEXt' + keyword + b' ' * (size - len(keyword))
    chunk = struct.pack('>I', size) + body + struct.pack('>I', zlib.crc32(body) & 0xffffffff)
    return png[:iend] + chunk + png[iend:]


def picture_changes(name, data):
    """(old, new, count) for each picture of PICTURES[name]; a picture
    replaced already is (new, new, count)"""
    changes = []
    for digest, new_file, count in PICTURES.get(name, []):
        with open(os.path.join(HERE, 'png', new_file), 'rb') as f:
            new = f.read()
        found = [png for png in pngs(data) if hashlib.sha256(png).hexdigest() == digest]
        # (a picture too short to hold new and its padding is not it)
        done = [png for png in pngs(data)
                if len(png) >= len(new) + 20 and png == pad_png(new, len(png))]
        if found:
            changes.append((found[0], pad_png(new, len(found[0])), count))
        elif done:
            changes.append((done[0], done[0], count))
        else:
            raise SystemExit('%s: neither the picture %s... nor %s' % (name, digest[:12], new_file))
    return changes


def read(path):
    with open(path, 'rb') as f:
        # the handler texts are kept with LF; a Windows checkout may give CRLF
        return f.read().replace(b'\r\n', b'\n')


def padded(old, new):
    """new, made as long as old with a comment line of spaces above its
    last line (the handler's "end")."""
    if len(new) + 5 > len(old):
        raise SystemExit('the new handler is %d bytes; the old one only %d' % (len(new), len(old)))
    head, last = new.rsplit(b'\n', 1)
    out = head + b'\n  --' + b' ' * (len(old) - len(new) - 5) + b'\n' + last
    assert len(out) == len(old)
    return out


def changes_for(name, data):
    changes = list(PATCHES.get(name, [])) + picture_changes(name, data)
    for old_file, new_file in REGIONS.get(name, []):
        old = read(os.path.join(HERE, 'scripts', old_file))
        new = read(os.path.join(HERE, 'scripts', new_file))
        changes.append((old, padded(old, new), 1))
    return changes


def patch(data, changes, name):
    for old, new, count in changes:
        if len(old) != len(new):
            raise SystemExit('%s: %r and %r differ in length' % (name, old[:40], new[:40]))
        found, done = data.count(old), data.count(new)
        if found == count:
            data = data.replace(old, new)
        elif not (found == 0 and done == count):
            raise SystemExit('%s: expected %d of %r (or of the new text), found %d and %d'
                             % (name, count, old[:60], found, done))
    return data


def main(argv):
    check = '--check' in argv
    stale = []
    for name in sorted(set(PATCHES) | set(REGIONS) | set(PICTURES)):
        path = os.path.join(TOOLSET, name)
        with open(path, 'rb') as f:
            data = f.read()
        new = patch(data, changes_for(name, data), name)
        if len(new) != len(data):
            raise SystemExit('%s: the size changed' % name)
        if new != data:
            if check:
                stale.append(name)
            else:
                with open(path, 'wb') as f:
                    f.write(new)
                print('changed %s' % name)
    if stale:
        print('not rebranded: %s (run tools/branding/patch_stacks.py)' % ', '.join(stale))
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
