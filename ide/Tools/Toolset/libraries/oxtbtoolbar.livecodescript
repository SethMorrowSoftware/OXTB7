script "oxtbtoolbar"

-- OXTB7: the look of the menu bar window (revMenubar): the toolbar's
-- pictures and the spacing of its buttons and of the menus above them.
--
-- revMenubar's preOpenStack ends in _revSizeToolbarButtons, which sends
-- oxtbToolbarSetup here. Nothing here adds a button, a menu or a menu
-- item, or changes what any of them does: only pictures, widths and
-- places change, and only in memory (no IDE stack is saved). If this file
-- is missing or anything here fails, the toolbar stays as the stack
-- itself lays it out.
--
-- The pictures are OXT-Beyond's modern toolbar look (Lucide icons, drawn
-- by tools/branding/draw_toolbar.py into resources/toolbar, each also at
-- twice the size, "@extra-high", which the engine takes by itself on a
-- screen of twice the density). Each is an image this library makes in
-- stack "revIcons", where the toolbar's old pictures are, named
-- "oxtbToolbar <file>" and referring to its file; the buttons point at
-- them. revIcons' own images are left as they were, so anything else that
-- uses them looks as before.
--
-- The widths: every toolbar button is as wide as its picture or its
-- label (measured plain and bold, since a toggle that is on shows its
-- label bold) and a margin each side, the groups of buttons apart with a
-- line between them, and the window as wide as the toolbar or the menus.
-- The View menu's Icons, Text and Full toolbar reset each button to its
-- cTopLeft, so that is set to the new place too. The menus (Windows and
-- Linux; on macOS the menus are the system's) are each as wide as its
-- title and the same margin, side by side; before, each had the width a
-- 2015 Mac font needed, so the gaps were uneven elsewhere.

constant kToolbarStack = "revMenubar"
constant kIconStack = "revIcons"
constant kImagePrefix = "oxtbToolbar "

-- button name, the picture's name (resources/toolbar), and whether the
-- button is a toggle (its hilited picture shows "on", not "pressed")
constant kButtons = "Object Properties,inspector,false|Edit Script,code,false|Message Box,message-box,false|Group Controls,group,true|Edit Group,edit-group,false|Select Grouped Controls,select-grouped,true|Suppress Messages,messages,true|Suppress Errors,errors,true|help1,dictionary,false|ResourceCenter,resources,false|Rev Online,sample-stacks,false|Tutorials,tutorials,false|Deploy,test,false"

-- the toolbar's groups, left to right, and the images that are the lines
-- between them
constant kGroups = "Object Properties,Edit Script,Message Box|Group Controls,Edit Group,Select Grouped Controls|Suppress Messages,Suppress Errors|help1,ResourceCenter,Rev Online,Tutorials,Deploy"
constant kDividers = "1233,1235,1237"
constant kSpareDividers = "1238"

constant kFirstLeft = 8
constant kButtonMargin = 3
constant kButtonGap = 2
constant kDividerGap = 7
constant kMinPicture = 28
constant kMenuLeft = 2
constant kMenuMargin = 7
constant kWindowMargin = 8

command oxtbToolbarSetup
   if there is no stack kToolbarStack then exit oxtbToolbarSetup
   lock screen
   try
      oxtbToolbarPictures
   catch tError
      oxtbLog "pictures", tError
   end try
   unlock screen
   -- the places once the window is open, when its fonts are the ones it
   -- draws with (in preOpenStack they are not yet: labels came out cut)
   send "oxtbToolbarLayoutAll" to me in 0 milliseconds
end oxtbToolbarSetup

command oxtbToolbarLayoutAll
   if there is no stack kToolbarStack then exit oxtbToolbarLayoutAll
   lock screen
   try
      if the platform is not "MacOS" then oxtbMenuLayout
   catch tError
      oxtbLog "menu layout", tError
   end try
   try
      oxtbToolbarLayout
   catch tError
      oxtbLog "toolbar layout", tError
   end try
   unlock screen
end oxtbToolbarLayoutAll

private command oxtbLog pWhat, pError
   try
      revInternal__Log "Message", "oxtbToolbar: the" && pWhat && "failed:" && line 1 of pError
   end try
end oxtbLog

-- The folder of the pictures, with a slash at its end
function oxtbToolbarFolder
   local tPath
   put the filename of me into tPath
   set the itemDelimiter to slash
   -- .../Toolset/libraries/oxtbtoolbar.livecodescript -> .../Toolset/
   delete item -2 to -1 of tPath
   return tPath & "/resources/toolbar/"
end oxtbToolbarFolder

-- The ID of the image showing resources/toolbar/<pName>.png, made the
-- first time; 0 when there is no such file
function oxtbToolbarImage pName
   local tName, tFile, tOldStack, tImage
   put kImagePrefix & pName into tName
   if there is an image tName of card 1 of stack kIconStack then
      return the short id of image tName of card 1 of stack kIconStack
   end if
   put oxtbToolbarFolder() & pName & ".png" into tFile
   if there is no file tFile then return 0
   put the defaultStack into tOldStack
   lock messages
   set the defaultStack to kIconStack
   create invisible image tName
   put it into tImage
   set the defaultStack to tOldStack
   set the filename of tImage to tFile
   unlock messages
   return the short id of tImage
end oxtbToolbarImage

-- Points each toolbar button at its pictures: its icon, its hilited icon
-- where it had one (on for a toggle, pressed for the others) and a
-- disabled one, drawn to be read, where the engine showed the icon as it
-- is. A button whose pictures are not all there keeps its own.
command oxtbToolbarPictures
   local tLine, tButton, tItem, tToggle, tIcon, tHilite, tDisabled, tDivider
   set the lineDelimiter to "|"
   set the itemDelimiter to comma
   repeat for each line tLine in kButtons
      put item 1 of tLine into tButton
      put item 2 of tLine into tItem
      put item 3 of tLine into tToggle
      if there is no button tButton of card 1 of stack kToolbarStack then next repeat
      put oxtbToolbarImage(tItem) into tIcon
      if tToggle then
         put oxtbToolbarImage(tItem & "-hilited") into tHilite
      else
         put oxtbToolbarImage(tItem & "-depressed") into tHilite
      end if
      put oxtbToolbarImage(tItem & "-disabled") into tDisabled
      if tIcon is 0 or tHilite is 0 or tDisabled is 0 then next repeat
      set the icon of button tButton of card 1 of stack kToolbarStack to tIcon
      if the hilitedIcon of button tButton of card 1 of stack kToolbarStack is not 0 then
         set the hilitedIcon of button tButton of card 1 of stack kToolbarStack to tHilite
      end if
      set the disabledIcon of button tButton of card 1 of stack kToolbarStack to tDisabled
   end repeat
   put oxtbToolbarFolder() & "divide.png" into tDivider
   if there is a file tDivider then
      repeat for each item tItem in kDividers
         if there is an image id tItem of card 1 of stack kToolbarStack then
            set the filename of image id tItem of card 1 of stack kToolbarStack to tDivider
         end if
      end repeat
   end if
end oxtbToolbarPictures

-- How wide a toolbar button must be: its picture or its label, plain or
-- bold, whichever is widest, and a margin each side
private function oxtbButtonWidth pButton
   local tStyle, tWidth
   put the textStyle of button pButton of card 1 of stack kToolbarStack into tStyle
   lock messages
   set the textStyle of button pButton of card 1 of stack kToolbarStack to "plain"
   put the formattedWidth of button pButton of card 1 of stack kToolbarStack into tWidth
   set the textStyle of button pButton of card 1 of stack kToolbarStack to "bold"
   put max(tWidth, the formattedWidth of button pButton of card 1 of stack kToolbarStack) into tWidth
   set the textStyle of button pButton of card 1 of stack kToolbarStack to tStyle
   unlock messages
   return max(tWidth, kMinPicture) + 2 * kButtonMargin
end oxtbButtonWidth

-- Lays the toolbar out, group by group, and sizes the window to it (or
-- to the menus, if they are wider)
command oxtbToolbarLayout
   local tGroup, tButton, tLeft, tTop, tWidth, tDividerNumber, tDivider, tRight, tAny, tStackLeft
   -- the engine gives a button's formatted width only once it is open
   if the formattedWidth of button "Message Box" of card 1 of stack kToolbarStack is 0 then exit oxtbToolbarLayout
   set the lineDelimiter to "|"
   set the itemDelimiter to comma
   put kFirstLeft into tLeft
   put 0 into tDividerNumber
   repeat for each line tGroup in kGroups
      put false into tAny
      repeat for each item tButton in tGroup
         if there is no button tButton of card 1 of stack kToolbarStack then next repeat
         if not the visible of button tButton of card 1 of stack kToolbarStack then next repeat
         if not tAny and tDividerNumber > 0 then
            -- the line before this group
            put item tDividerNumber of kDividers into tDivider
            if there is an image id tDivider of card 1 of stack kToolbarStack then
               set the left of image id tDivider of card 1 of stack kToolbarStack to tLeft + kDividerGap - kButtonGap
               set the visible of image id tDivider of card 1 of stack kToolbarStack to true
               put the right of image id tDivider of card 1 of stack kToolbarStack + kDividerGap into tLeft
            end if
         end if
         put true into tAny
         put oxtbButtonWidth(tButton) into tWidth
         put item 2 of the topLeft of button tButton of card 1 of stack kToolbarStack into tTop
         set the width of button tButton of card 1 of stack kToolbarStack to tWidth
         set the topLeft of button tButton of card 1 of stack kToolbarStack to tLeft, tTop
         if the cTopLeft of button tButton of card 1 of stack kToolbarStack is not empty then
            set the cTopLeft of button tButton of card 1 of stack kToolbarStack to tLeft, item 2 of the cTopLeft of button tButton of card 1 of stack kToolbarStack
         end if
         put tLeft + tWidth into tRight
         put tRight + kButtonGap into tLeft
      end repeat
      if tAny then add 1 to tDividerNumber
   end repeat
   -- a line not needed (a group with no button shown) stays hidden
   repeat with tDividerNumber = tDividerNumber to the number of items of kDividers
      put item tDividerNumber of kDividers into tDivider
      if there is an image id tDivider of card 1 of stack kToolbarStack then
         set the visible of image id tDivider of card 1 of stack kToolbarStack to false
      end if
   end repeat
   repeat for each item tDivider in kSpareDividers
      if there is an image id tDivider of card 1 of stack kToolbarStack then
         set the visible of image id tDivider of card 1 of stack kToolbarStack to false
      end if
   end repeat
   -- the window: as wide as the toolbar or the menus
   put max(tRight, oxtbMenusRight()) + kWindowMargin into tRight
   put the left of stack kToolbarStack into tStackLeft
   set the width of stack kToolbarStack to tRight
   set the left of stack kToolbarStack to tStackLeft
   if there is a button "Divider" of card 1 of stack kToolbarStack then
      set the width of button "Divider" of card 1 of stack kToolbarStack to tRight
      set the left of button "Divider" of card 1 of stack kToolbarStack to 0
   end if
end oxtbToolbarLayout

-- The right of the last menu (0 on macOS, where the menus are the system's)
private function oxtbMenusRight
   local tRight, tId
   if the platform is "MacOS" then return 0
   if there is no group "revMenubar" of card 1 of stack kToolbarStack then return 0
   put 0 into tRight
   repeat for each line tId in oxtbMenuIds()
      put max(tRight, the right of button id tId of card 1 of stack kToolbarStack) into tRight
   end repeat
   return tRight
end oxtbMenusRight

-- The IDs of the menus, left to right
private function oxtbMenuIds
   local tList, tCount, tN, tId, tIds
   put the number of buttons of group "revMenubar" of card 1 of stack kToolbarStack into tCount
   repeat with tN = 1 to tCount
      put the short id of button tN of group "revMenubar" of card 1 of stack kToolbarStack into tId
      put the left of button id tId of card 1 of stack kToolbarStack & comma & tId & return after tList
   end repeat
   sort lines of tList numeric by item 1 of each
   repeat for each line tN in tList
      if tN is not empty then put item 2 of tN & return after tIds
   end repeat
   delete the last char of tIds
   return tIds
end oxtbMenuIds

-- Each menu as wide as its title and a margin each side, side by side
command oxtbMenuLayout
   local tLeft, tId, tWidth, tTop
   if there is no group "revMenubar" of card 1 of stack kToolbarStack then exit oxtbMenuLayout
   put kMenuLeft into tLeft
   repeat for each line tId in oxtbMenuIds()
      if not the visible of button id tId of card 1 of stack kToolbarStack then next repeat
      put the formattedWidth of button id tId of card 1 of stack kToolbarStack into tWidth
      if tWidth is 0 then exit oxtbMenuLayout
      put tWidth + 2 * kMenuMargin into tWidth
      put the top of button id tId of card 1 of stack kToolbarStack into tTop
      set the width of button id tId of card 1 of stack kToolbarStack to tWidth
      set the topLeft of button id tId of card 1 of stack kToolbarStack to tLeft, tTop
      add tWidth to tLeft
   end repeat
end oxtbMenuLayout
