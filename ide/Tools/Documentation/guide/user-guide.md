# OXTB7 User Guide

OXTB7 (OpenXTalk Beyond 7) is a free, open source xTalk development
environment. You build programs with an English-like scripting language
in the HyperCard tradition: you lay out stacks of cards with buttons,
fields and other controls, and write scripts that answer what the user
does.

```
on mouseUp
   put "Hello, world!" into field "Greeting"
end mouseUp
```

This guide shows the IDE: its windows, menus and tools, how to make your
first stack, how to find what goes wrong in a script, and how to turn a
stack into an application for Windows, macOS, Linux and the other
systems OXTB7 builds for. Every word of the language is in the
Dictionary (Help > Dictionary).

OXTB7 runs on the LiveCode Community 7 engine and carries on from
LiveCode Community 7.1.4 and OXT Lite 7. It stays on that engine on
purpose, so that the stacks people already have keep running: it has no
widgets and no LiveCode Builder. For those, see
[OXT-Beyond](https://github.com/SethMorrowSoftware/OpenXTalk-Beyond).

## Your first stack

1. Choose File > New Mainstack. A new, empty window opens: a stack with
   one card.
2. In the Tools palette, click **Edit**, then drag a **Button** onto the
   card.
3. With the button selected, click **Inspector** in the toolbar. Change
   its Name to `Hello`.
4. Click **Code** in the toolbar. The Script Editor opens with the
   button's script. Type:

   ```
   on mouseUp
      answer "Hello, world!"
   end mouseUp
   ```

   then click **Apply**.
5. Click **Run** in the Tools palette, and click the button. A dialog
   says "Hello, world!".
6. Choose File > Save. Give the stack a name; OXTB7 saves it as a
   `.oxtstack` file.

**Run** and **Edit** are the two ways of working with a stack. While
Run is on, clicks go to your stack, as they will for its users. While
Edit is on, clicks select controls so that you can move, size and
change them. Ctrl+9 and Ctrl+0 (Cmd on macOS) switch between the two.

## Stacks, cards and controls

A **stack** is a window, and a file. It holds one or more **cards**,
and shows one card at a time: a card is a screen of your program. A
stack file has one **mainstack**, and may hold **substacks**, other
windows that are saved in the same file (File > New Substack).

**Controls** are what a card shows: buttons, fields, scrollbars,
images, graphics and players. A **group** holds controls together; a
group can be placed on many cards, so that a set of controls (a
navigation bar, a title) is the same on each.

Each object (a stack, a card, a group or a control) has **properties**,
such as its name, its place, its colour and its text, which you set in
the Inspector or from a script. Each object also has a **script**.

When something happens, the engine sends a **message** to the object it
happened to: `mouseUp` when the user clicks a button, `openCard` when a
card opens, `closeStack` when a window closes. A **handler** for that
message in the object's script runs. A message no handler takes goes on
along the **message path**: from the control to its group, then the
card, then the stack, then the mainstack, and then the engine. So a
handler in a card's script answers clicks on every button of the card
that has none of its own.

## Writing scripts

A script is made of handlers. A handler begins with `on`, `command` or
`function` and ends with `end`:

```
on mouseUp
   local tName
   ask "What is your name?"
   if it is empty then exit mouseUp
   put it into tName
   put greeting(tName) into field "Message"
end mouseUp

function greeting pName
   return "Hello," && pName & "!"
end greeting
```

- `put`, `get` and `set` move values about: `put 3 into tCount`,
  `set the textColor of field 1 to "red"`.
- **Containers** hold values: variables, fields, and `it`, which `ask`,
  `answer`, `get` and others fill.
- **Chunks** name a part of a value: `word 2 of line 3 of field
  "Notes"`, `char 1 to 5 of tText`, `item -1 of tList`.
- `if ... then ... else`, `repeat` and `switch` decide what runs, and
  how often.
- `--` starts a comment; `&` joins two values, and `&&` joins them with
  a space.

With Preferences > Script Editor > **Strict Compilation Mode** on, every
variable has to be declared (`local tName`) before it is used, so a
misspelt name is an error when you apply the script, not a quiet
mistake when it runs.

Every command, function, property and message is in the Dictionary,
with examples. In the Script Editor, the Documentation pane shows the
Dictionary's entry for the word you are typing.

## The IDE's windows

### The menu bar and toolbar

![The menu bar and toolbar](images/toolbar.png)

The menu bar holds the IDE's menus:

- **File**: new stacks, opening, closing and saving them, importing
  pictures and sounds, printing, and the Standalone Application Settings.
- **Edit**: cut, copy and paste, Duplicate and Replicate, Find and
  Replace, and Preferences.
- **Tools**: the Browse (Run) and Pointer (Edit) tools, the Tools
  palette, the Application and Project Browsers, the Message Box and
  the Menu Builder.
- **Object**: the inspectors and scripts of the selected object, its
  card and its stack; groups; new cards and controls; flipping,
  rotating and lining up controls; their order front to back.
- **Text**: the font, size, style and colour of the selected text.
- **Development**: the Object and Image Libraries, plugins, Script
  Debug Mode and breakpoints, the Message Watcher, Suppress Errors and
  Suppress Messages, and Suspend Development Tools.
- **View**: going from card to card, the toolbar's look, rulers, the
  grid, the backdrop, the look of the controls (Look and Feel) and
  invisible objects.
- **Window**: every open stack.
- **Help**: this guide, the Dictionary, the Start Center, the Resource
  Center, the forums, release notes, and About OXTB7.

The toolbar under it has the tools you use most: **Inspector**,
**Code** (the selected object's script) and **Message Box**; **Group**,
**Edit Group** and **Select Grouped**; **Messages** and **Errors**,
which turn off the messages the engine sends and the error dialog while
you work; **Dictionary**; and **Test**, which runs the stack on the Android
device chosen in Development > Test Target. Preferences > Appearance
chooses the toolbar's look, and View > Toolbar Text and Toolbar Icons
what it shows.

### The Tools palette

![The Tools palette](images/tools.png)

The Tools palette has the **Run** and **Edit** switch at its top, a
**Filter** to find a control by its name, the **controls** (buttons,
check boxes, fields, lists, tables, the data grid, scrollbars, menus,
players and more), and the **shapes and paint** tools for graphics and
for painting in images. Drag a control onto a card, or double-click it
to put one on the card in front.

### The Inspector

![The Inspector](images/inspector.png)

The Inspector (Object > Object Inspector, or **Inspector** in the
toolbar) shows the properties of the selected object, in sections that
the menu at its top chooses: **Basic Properties**, **Icons & Border**,
**Colors & Patterns**, **Geometry**, **Graphic Effects**, **Blending**,
**Size & Position**, **Text Formatting**, **Custom Properties** and
**Property Profiles**, and sections of their own for fields (Contents,
Table) and stacks (Stack Files, External References). A change takes
effect at once. The lock at its top right keeps it on one object while
you select others. Object > Card Inspector and Stack Inspector show
the card's and the stack's.

Custom properties are your own: any name, any value, kept with the
object when the stack is saved. `set the cScore of this card to 10`
makes one from a script.

### The Script Editor

![The Script Editor](images/script-editor.png)

The Script Editor opens with **Code** in the toolbar, Object > Object
Script, or Ctrl+E (Cmd+E). Its list on the left shows the script's
handlers; click one to go to it. **Apply** compiles the script and makes
it the object's. If it does not compile, the **Errors** pane at the
bottom says why and on which line, and the script's handlers do not run
until it does. The other panes
show the **Variables** of a running script, the **Documentation** of
the word you are typing, your **Breakpoints**, and **Search Results**.

### The Message Box

![The Message Box](images/message-box.png)

The Message Box (Tools > Message Box, Ctrl+M) runs what you type, at
once, on the stack in front: `put the long name of this card`,
`go next card`, `set the backgroundColor of this card to "white"`.
Its buttons along the top switch it to **Multiple Lines**, for several
lines at a time, and to lists of the global properties, global
variables, pending messages, front and back scripts, and the stacks in
use. The name at its top is the stack it works on.

### The Project Browser and Application Browser

![The Project Browser](images/project-browser.png)

The Project Browser (Tools > Project Browser) shows each open stack as
a tree of its cards, groups and controls, with how many lines each
script has. Click a control to select it, its eye to show or hide it,
and its lock to keep it from being selected. The Application Browser
(Tools > Application Browser) lists the open stacks and their cards;
choose a card to see a table of its controls.

### The Dictionary, Start Center and Resource Center

![The Dictionary](images/dictionary.png)

The **Dictionary** (Help > Dictionary, or **Dictionary** in the
toolbar) has every word of the language: what it does, how to write
it, and examples. Type in its search box, or choose a group on the
left.

![The Start Center](images/start-center.png)

The **Start Center** (Help > Start Center) opens the stacks you used
last, this guide, the release notes, the Dictionary and the sample
projects. Preferences > General chooses whether it opens when OXTB7
starts.

![The Resource Center](images/resource-center.png)

The **Resource Center** (Help > Resource Center) has tutorials, sample
scripts and sample projects. A sample script runs in it, beside its
code, so you can see what it does.

### More tools

- **Find and Replace** (Edit > Find and Replace, Ctrl+F) searches the
  names, scripts, text and custom properties of the objects in a stack,
  and replaces what it finds.
- **Replicate** (Edit > Replicate) makes many copies of the selected
  controls at once, each moved, turned or scaled a little further.
- **Menu Builder** (Tools > Menu Builder) makes a stack's menu bar: its
  menus, their items and their keyboard shortcuts.
- **Object Library** and **Image Library** (Development menu) hold
  ready-made controls and pictures to drag onto a card.
- **Message Watcher** (Development menu) lists the messages and
  handlers as they run while you use a stack; Suppress hides the ones
  you do not need to see.
- **Plugins** (Development menu) are stacks that add to the IDE. Put
  your own in the Plugins folder of your OXTB folder (see
  [Files and folders](#files-and-folders)); Plugin Settings chooses when
  each opens.

## Finding what goes wrong

When a script fails while you work, the error window says what failed,
in which object and on which line. **Script** opens that line in the
Script Editor.

To watch a script as it runs, turn on Development > **Script Debug
Mode**, then set a **breakpoint**: click beside a line's number in the
Script Editor, and a red dot marks it. The script stops before that
line and the Script Editor shows it, with the value of each variable in
the Variables pane. The Script Editor's Debug menu then steps through
the script: **Step Into** (F11), **Step Over** (F10) and **Step Out**
(Shift+F11), or goes on (**Run**, F5) or stops it (**Stop**,
Shift+F5). `breakpoint` in a script stops there too.

- **Errors** in the toolbar (Development > Suppress Errors) keeps the
  error window from opening.
- **Messages** in the toolbar (Development > Suppress Messages) keeps
  the engine from sending messages such as `openCard`, so that a stack
  whose scripts are broken can be opened and mended.
- Development > **Suspend Development Tools** hides the IDE, so that
  you can try a stack as its users will. A small window brings the IDE
  back.

## Preferences

Edit > Preferences (OXTB7 > Preferences on macOS) has these panes:

| Pane | What it sets |
| --- | --- |
| General | Property names or descriptions in the Inspector, shortcuts, the Start Center at start-up |
| Files & Memory | What closing a stack does, the recent files, the format older stacks are saved in, and your OXTB folder (User Extensions) |
| Appearance | Rulers and grid, the backdrop and selection colours, tool tips, the toolbar's look, and on Linux the Interface size |
| Object Sizes | The size of new controls |
| Script Editor | The editor's font, colours and indenting, Strict Compilation Mode, and whether scripts open in tabs |
| Documentation | The Dictionary's columns |
| Property Profiles | Profiles: one control with several sets of properties |
| Application Browser | What it lists, and what a double-click does |
| Mobile Support | Where the Android SDK and JDK are, for Android standalones |
| Compatibility | The old database drivers and the database query builder |
| Updates | Check for Updates |
| Project Browser | Thumbnails, the order of controls, and its text |

**Reset All Preferences to Defaults**, at the bottom, puts every
preference back as it was when OXTB7 was new.

On Linux, Preferences > Appearance > **Interface size** draws OXTB7
larger, for a large screen or a dense one: 100% (as it is when new),
125%, 150%, 175% or 200%. OXTB7's windows grow at once, their words,
their pictures and the Tools palette's tools with them. The stacks you
are making stay at their real size and place on the screen, so you see
them as their users will. Their menus and tool tips are drawn at the
Interface size. A stack's size, its text sizes and what it saves stay as
they are, and an application you build is not affected. A larger size
fits less on the screen, so an OXTB7 window that would open partly off
it is moved onto it, and made smaller if it can be. On Windows and
macOS, the desktop's own display settings do this.

## Making an application

A stack becomes an application of its own, a **standalone**, that runs
without OXTB7.

![The Standalone Application Settings](images/standalone-settings.png)

1. Open the stack and choose File > Standalone Application Settings.
2. **General**: the standalone's name, and the libraries it needs
   (leave "Search for required inclusions" on to let OXTB7 find them).
3. **Stacks** and **Copy Files**: other stacks and files to go with it.
4. Turn on each platform to build for, and fill in its pane: **Linux**,
   **Windows** (its icon, version and copyright), **macOS** (its
   bundle identifier, icon and version), **BSD**, **SteamOS**,
   **Haiku** and **Android**.
5. Choose File > Save as Standalone Application, and a folder. OXTB7
   writes one folder for each platform there.

Each OXTB7 download has the engines to build for its own system. To
build for the others, download **OXTB7-runtimes.zip** from
[OXTB7's site](https://sethmorrowsoftware.github.io/OXTB7/) and unzip it
into your OXTB folder; its README says where. The Standalone Settings
then offer every platform.

A macOS application built by OXTB7 is not notarized by Apple, so
another Mac may refuse to open it the first time: there, open System
Settings > Privacy & Security and choose Open Anyway.

## Files and folders

OXTB7 opens and saves these files:

| File | What it is |
| --- | --- |
| `.oxtstack` | An OXTB7 stack |
| `.livecode`, `.rev` | A stack saved by LiveCode, Revolution or OXT Lite; OXTB7 keeps the file's name when it saves it |
| `.livecodescript`, `.oxtscript` | A script-only stack: a stack that is only a script, as text |

OXTB7 opens stacks saved in the 7.0 file format or an older one. A
stack saved by LiveCode 8 or later, or by OXT-Beyond, in their newer
format has to be saved in the 7.0 format there first (File > Save As,
Legacy LiveCode Stack (7.0)), and it must not use widgets.

OXTB7 saves stacks in the 7.0 format. File > Save As can save one in an
older format (5.5, 2.7 or 2.4) for an older engine, and Preferences >
Files & Memory can keep a stack that was in an older format in it when
you save.

**Your OXTB folder** holds your plugins, externals and the extra
standalone engines: My OXTB in Documents on Windows and macOS, and
`~/my_oxtb` on Linux. OXTB7 makes it when it starts, with a Plugins and
an Externals folder in it. If you used OXT Lite 7, OXTB7 keeps using its
folder (My OXTL, `~/my_oxtl`) until there is a My OXTB. Preferences >
Files & Memory shows the folder in use.

**Your preferences** are kept in `oxtb7.rev`. The first time OXTB7
starts, it copies OXT Lite 7's preferences, if there are any, so your
settings carry over; OXT Lite 7 keeps its own.

## Keyboard shortcuts

On macOS, use Cmd where this says Ctrl.

| Keys | Does |
| --- | --- |
| Ctrl+O | Open Stack |
| Ctrl+W | Close |
| Ctrl+S | Save |
| Ctrl+P | Print Card |
| Ctrl+Q | Quit |
| Ctrl+Z | Undo |
| Ctrl+X, Ctrl+C, Ctrl+V | Cut, Copy, Paste |
| Ctrl+D | Duplicate |
| Ctrl+A | Select All |
| Ctrl+F | Find and Replace |
| Ctrl+9 | Browse (Run) tool |
| Ctrl+0 | Pointer (Edit) tool |
| Ctrl+T | Tools palette |
| Ctrl+M | Message Box |
| Ctrl+K | Stack Inspector |
| Ctrl+E | Object Script |
| Ctrl+G | Group Selected |
| Ctrl+R | Edit Group |
| Ctrl+N | New Card |
| Ctrl+[ and Ctrl+] | Move Backward, Move Forward |
| Ctrl+; | Plain text |
| Ctrl+B, Ctrl+I, Ctrl+U | Bold, Italic, Underline |
| Ctrl+1 to Ctrl+5 | Go to the first, previous, next, last and recent card |

## Getting help

- **Help > Dictionary**: every word of the language.
- **Help > Forums**: the [OpenXTalk forums](https://www.openxtalk.org/forum/),
  where the community asks, answers and shares stacks.
- **Help > Report a Bug**: [OXTB7's issues](https://github.com/SethMorrowSoftware/OXTB7/issues)
  on GitHub. Say what you did, what you saw, and which system you use.
- **Help > Release Notes**: what changed in each version.
- **Help > Check for Updates**: whether there is a newer OXTB7.

The guide of the engine OXTB7 grew from, written in 2010, goes further
into the language: [open it as a PDF](../pdf/the%20IDE%20User%20Guide.pdf),
or with Launch PDF on the Resource Center's User Guide page. Much of
what it says about the IDE's windows has changed since.

OXTB7 is free software under the GNU General Public License, version 3.
Help > License has its terms.
