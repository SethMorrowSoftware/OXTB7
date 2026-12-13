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
-- The pictures are line icons in OXT-Beyond's grey and orange, drawn to
-- read on the IDE's light look and its dark one (drawn by
-- tools/branding/draw_toolbar.py into resources/toolbar, each also at two
-- and four times the size, "@extra-high" and "@ultra-high", which the
-- engine takes by itself on a denser screen). Each is an image this
-- library makes in stack "revIcons", where the toolbar's old pictures
-- are, named "oxtbToolbar <file>" and referring to its file; the buttons
-- point at them. revIcons' own images are left as they were, so anything
-- else that uses them looks as before. The Tools palette's pictures are
-- set the same way, by oxtbToolsSetup at the end of this file.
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
constant kToolsStack = "revTools"
constant kToolsPrefix = "oxtbTools "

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
      -- the Classic look keeps the toolbar's own pictures (but is spaced
      -- as the others: its own places cut and overlapped labels)
      if oxtbLook() is not "classic" then oxtbToolbarPictures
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

-- The folder of the toolbar's pictures in the look chosen, with a slash
-- at its end
function oxtbToolbarFolder
   return oxtbResources() & oxtbLookFolder("toolbar") & "/"
end oxtbToolbarFolder

--------------------------------------------------------------- Looks

-- The look of the toolbar and the Tools palette, chosen in Preferences >
-- Appearance (oxtbPrefsAppearance) and kept in the preferences file as
-- cOxtbToolbarLook of stack "revPreferences". Each colour is the same
-- pictures with another accent (tools/branding/draw_toolbar.py, LOOKS):
-- orange is resources/toolbar and resources/tools, the others
-- resources/toolbar-<look> and resources/tools-<look>. "classic" leaves
-- the toolbar's and the Tools palette's pictures as the IDE's own stacks
-- have them, as OXT Lite 7 showed them; the buttons and menus are still
-- spaced evenly (OXT Lite 7's own places cut and overlapped labels on
-- Linux and Windows) and the palette still widened on Linux. A colour takes effect at once;
-- Classic, or leaving it, when OXTB7 next starts.
constant kLookPref = "cOxtbToolbarLook"
constant kLooks = "orange,green,blue,graphite,classic"
constant kLookNames = "Orange|Hunter green|Blue|Graphite|Classic (OXT Lite 7)"

-- The look chosen: one of kLooks, orange when none or another is set
function oxtbLook
   local tLook, tProp
   put kLookPref into tProp
   try
      put the tProp of stack "revPreferences" into tLook
   end try
   if tLook is among the items of kLooks then return tLook
   return "orange"
end oxtbLook

-- resources/<pBase> for orange, resources/<pBase>-<look> for another
-- colour whose folder is there (else orange's)
function oxtbLookFolder pBase
   local tLook
   put oxtbLook() into tLook
   if tLook is among the items of "orange,classic" then return pBase
   if there is no folder (oxtbResources() & pBase & "-" & tLook) then return pBase
   return pBase & "-" & tLook
end oxtbLookFolder

-- The name Preferences shows for pLook, and the look a name stands for
function oxtbLookName pLook
   set the itemDelimiter to comma
   get itemOffset(pLook, kLooks)
   if it is 0 then return empty
   set the itemDelimiter to "|"
   return item it of kLookNames
end oxtbLookName

function oxtbLookOf pName
   set the itemDelimiter to "|"
   get itemOffset(pName, kLookNames)
   if it is 0 then return empty
   set the itemDelimiter to comma
   return item it of kLooks
end oxtbLookOf

-- Chooses pLook. A colour shows at once; Classic, or leaving it, when
-- OXTB7 next starts. Returns "restart" then, else empty.
command oxtbSetToolbarLook pLook
   local tOld, tProp
   if pLook is not among the items of kLooks then return empty
   put oxtbLook() into tOld
   put kLookPref into tProp
   set the tProp of stack "revPreferences" to pLook
   if tOld is "classic" or pLook is "classic" then
      if tOld is not pLook then return "restart"
      return empty
   end if
   try
      oxtbLookRefresh
   catch tError
      oxtbLog "look", tError
   end try
   return empty
end oxtbSetToolbarLook

-- Points every picture this library made at its file in the look chosen;
-- the buttons show them at once, as they point at the same images
command oxtbLookRefresh
   local tName, tFile, tStack, tIcon
   if there is no stack kIconStack then exit oxtbLookRefresh
   lock screen
   repeat with i = 1 to the number of images of card 1 of stack kIconStack
      put the short name of image i of card 1 of stack kIconStack into tName
      if tName begins with kImagePrefix then
         put oxtbToolbarFolder() & char (the number of chars of kImagePrefix + 1) to -1 of tName & ".png" into tFile
      else if tName begins with kToolsPrefix then
         put oxtbResources() & oxtbLookFolder("tools") & "/" & char (the number of chars of kToolsPrefix + 1) to -1 of tName & ".png" into tFile
      else
         next repeat
      end if
      if there is a file tFile and the filename of image i of card 1 of stack kIconStack is not tFile then
         set the filename of image i of card 1 of stack kIconStack to tFile
      end if
   end repeat
   -- a button draws its picture again only when its icon is set
   repeat for each item tStack in kToolbarStack & comma & kToolsStack
      if there is no stack tStack then next repeat
      repeat with i = 1 to the number of buttons of card 1 of stack tStack
         put the icon of button i of card 1 of stack tStack into tIcon
         if tIcon is not an integer or tIcon is 0 then next repeat
         set the icon of button i of card 1 of stack tStack to 0
         set the icon of button i of card 1 of stack tStack to tIcon
      end repeat
   end repeat
   unlock screen
end oxtbLookRefresh

-- Preferences > Appearance: a "Toolbar look" menu under the tooltip
-- delay, made each time the card opens (in memory; the Preferences
-- window's stack is never saved). revpreferencesgui.rev's Appearance card
-- sends this from its preOpenCard.
constant kPrefsMenu = "oxtbToolbarLook"
constant kPrefsLabel = "oxtbToolbarLookLabel"
constant kPrefsNote = "oxtbToolbarLookNote"

command oxtbPrefsAppearance pCard
   local tGroup, tMenu, tLabel, tNote, tTop, tNames
   if pCard is empty then put the long id of the target into pCard
   put the long id of group "Appearance" of pCard into tGroup
   put the bottom of field "tooltip delay" of tGroup + 12 into tTop
   lock messages
   if there is no button kPrefsMenu of tGroup then
      clone button "Rulers" of tGroup
      put it into tMenu
      set the name of tMenu to kPrefsMenu
      set the script of tMenu to "on menuPick pName" & cr & \
            "   dispatch " & quote & "oxtbPrefsLookPicked" & quote & " to stack " & quote & "oxtbToolbar" & quote & " with pName, the long id of me" & cr & \
            "end menuPick"
      set the toolTip of tMenu to "The colour of the toolbar's and the Tools palette's pictures, or the classic toolbar"
      clone field "Label Field" of tGroup
      put it into tLabel
      set the name of tLabel to kPrefsLabel
      set the text of tLabel to "Toolbar look:"
      clone field "Label Field" of tGroup
      put it into tNote
      set the name of tNote to kPrefsNote
      set the textAlign of tNote to "left"
      set the text of tNote to "Takes effect when OXTB7 next starts."
      set the visible of tNote to false
   end if
   put the long id of button kPrefsMenu of tGroup into tMenu
   put the long id of field kPrefsLabel of tGroup into tLabel
   put the long id of field kPrefsNote of tGroup into tNote
   set the rect of tLabel to the left of field "Label Field" of tGroup, tTop, \
         the right of field "Label Field" of tGroup, tTop + the height of field "Label Field" of tGroup
   set the rect of tMenu to the left of button "Rulers" of tGroup, tTop, \
         the left of button "Rulers" of tGroup + 150, tTop + the height of button "Rulers" of tGroup
   set the rect of tNote to the left of tMenu, the bottom of tMenu + 2, \
         the right of tGroup - 8, the bottom of tMenu + 2 + the height of tLabel
   put kLookNames into tNames
   replace "|" with cr in tNames
   set the text of tMenu to tNames
   set the label of tMenu to oxtbLookName(oxtbLook())
   unlock messages
end oxtbPrefsAppearance

-- The Toolbar look menu's choice: pName as it shows it, pMenu the menu
command oxtbPrefsLookPicked pName, pMenu
   local tLook
   put oxtbLookOf(pName) into tLook
   if tLook is empty then exit oxtbPrefsLookPicked
   oxtbSetToolbarLook tLook
   set the visible of field kPrefsNote of the owner of pMenu to (the result is "restart")
   set the label of pMenu to pName
end oxtbPrefsLookPicked

-- Toolset/resources/, with a slash at its end
private function oxtbResources
   local tPath
   put the filename of me into tPath
   set the itemDelimiter to slash
   -- .../Toolset/libraries/oxtbtoolbar.livecodescript -> .../Toolset/
   delete item -2 to -1 of tPath
   return tPath & "/resources/"
end oxtbResources

-- The ID of the image showing resources/toolbar/<pName>.png, made the
-- first time; 0 when there is no such file
function oxtbToolbarImage pName
   return oxtbPicture("toolbar", kImagePrefix, pName)
end oxtbToolbarImage

-- The ID of the image showing resources/<pFolder>/<pName>.png, an image of
-- stack revIcons named pPrefix & pName, made the first time; 0 when there
-- is no such file. Its file's @extra-high and @ultra-high versions are
-- the engine's to choose by the screen's density.
private function oxtbPicture pFolder, pPrefix, pName
   local tName, tFile, tOldStack, tImage
   put pPrefix & pName into tName
   put oxtbResources() & oxtbLookFolder(pFolder) & "/" & pName & ".png" into tFile
   if there is an image tName of card 1 of stack kIconStack then
      return the short id of image tName of card 1 of stack kIconStack
   end if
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
end oxtbPicture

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
   -- every title is centred in its menu but Text's, which the stack has
   -- left aligned, so the gap before it was narrower and after it wider
   if there is a button "Text" of group "revMenubar" of card 1 of stack kToolbarStack then
      if the textAlign of button "Text" of group "revMenubar" of card 1 of stack kToolbarStack is "left" then
         set the textAlign of button "Text" of group "revMenubar" of card 1 of stack kToolbarStack to "center"
      end if
   end if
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

----------------------------------------------------------- Tools palette

-- OXTB7: the Tools palette's pictures (revTools), drawn by
-- tools/branding/draw_tools.py into resources/tools at 1x, 2x and 4x.
-- revTools' preOpenStack sends oxtbToolsSetup here each time the palette
-- opens, after it has set each button's pictures for the platform. Only
-- pictures change, and only in memory: no button moves or changes what it
-- does, and revtools.rev and revicons.rev keep their own pictures. If
-- this file is missing or anything here fails, the palette keeps them.

-- (kToolsStack and kToolsPrefix are at the top, beside the toolbar's)

-- an object tool's button ID and picture; under the mouse the button is
-- hilited and shows <picture>-hover
constant kObjectTools = "1692,tool-button|1693,tool-default-button|1694,tool-checkbox|1695,tool-tab-panel|1696,tool-rectangle-button|1697,tool-label|1698,tool-field|1699,tool-radio|1700,tool-scrolling-field|1701,tool-table|1702,tool-list|1703,tool-data-grid|1704,tool-option-menu|1705,tool-pulldown-menu|1706,tool-combo-box|1714,tool-little-arrows|1715,tool-slider|1716,tool-progress|1719,tool-scrollbar|1725,tool-image|1762,tool-popup-menu|1764,tool-player"

-- a graphic or paint tool's, and Run's and Edit's (Windows' and Linux'
-- switchers), button ID and picture; chosen, it shows <picture>-on
constant kChoiceTools = "1835,draw-rectangle|1829,draw-round-rect|1832,draw-oval|1831,draw-reg-poly|1833,draw-line|1834,draw-polygon|1830,draw-curve|1593,paint-select|1597,paint-bucket|1594,paint-spray|1592,paint-eraser|1596,paint-pencil|1595,paint-brush|1839,tool-run|1944,tool-run|1840,tool-edit|1945,tool-edit"

-- the two menus of shapes, which show the one chosen: button ID, the
-- custom property that names a shape's picture, and the picture
constant kShapeMenus = "1587,cRectangleIcon,draw-rectangle|1587,cRoundedIcon,draw-round-rect|1587,cOvalIcon,draw-oval|1587,cRegularIcon,draw-reg-poly|1587,cPolygonIcon,draw-polygon|1850,cFreeHandIcon,paint-freehand|1850,cLineIcon,draw-line"

-- the custom properties revTools' preOpenStack takes a button's pictures
-- from on each platform
constant kIconProps = "cWinIcon,cWinVistaIcon,cLinuxIcon,cMacIcon"
constant kHiliteProps = "cWinHiliteIcon,cWinVistaHiliteIcon,cLinuxHiliteIcon,cMacHiliteIcon"

command oxtbToolsSetup
   if there is no stack kToolsStack or there is no stack kIconStack then exit oxtbToolsSetup
   lock screen
   try
      if oxtbLook() is not "classic" then oxtbToolsPictures
   catch tError
      oxtbLog "tools' pictures", tError
   end try
   try
      oxtbToolsWiden
   catch tError
      oxtbLog "tools' width", tError
   end try
   unlock screen
end oxtbToolsSetup

-- Linux: the Tools palette is at least kToolsLinuxWidth wide, its tools
-- in the middle. KDE Plasma's window manager would not move it by its
-- title bar, or with Alt, while it was 87 points wide (from 102 it does).
-- Every control on its card moves right by half of what the palette
-- grows, and so do the places revTools' own scripts put its groups back
-- to (cVisibleLoc of the switchers, cOnScreenLoc of the paint tools), so
-- showing and hiding them keeps them in the middle. The controls the
-- palette keeps out of sight left or right of its window stay where they
-- are, out of sight. Done once for each
-- time the stack is loaded (cOxtbShift says it was), in memory only.
constant kToolsLinuxWidth = 112
constant kToolsLocProps = "cVisibleLoc,cOnScreenLoc"

command oxtbToolsWiden
   local tStack, tShift, tCard, tControl, tProp, tLoc, tRect, tOldWidth
   if the platform is not "Linux" then exit oxtbToolsWiden
   put the long id of stack kToolsStack into tStack
   if the cOxtbShift of tStack is not empty then exit oxtbToolsWiden
   if the width of tStack >= kToolsLinuxWidth then exit oxtbToolsWiden
   put the width of tStack into tOldWidth
   put (kToolsLinuxWidth - tOldWidth) div 2 into tShift
   put the long id of card 1 of tStack into tCard
   repeat with i = 1 to the number of controls of tCard
      put the long id of control i of tCard into tControl
      if the long id of the owner of tControl is not tCard then next repeat
      if the left of tControl < 0 or the left of tControl >= tOldWidth then next repeat
      set the left of tControl to the left of tControl + tShift
      repeat for each item tProp in kToolsLocProps
         put the tProp of tControl into tLoc
         if tLoc is not a point then next repeat
         set the tProp of tControl to (item 1 of tLoc + tShift) & comma & item 2 of tLoc
      end repeat
   end repeat
   put the rect of tStack into tRect
   set the rect of tStack to item 1 of tRect, item 2 of tRect, item 1 of tRect + kToolsLinuxWidth, item 4 of tRect
   set the cOxtbShift of tStack to tShift
end oxtbToolsWiden

-- The ID of the image showing resources/tools/<pName>.png (0 if none)
function oxtbToolsImage pName
   return oxtbPicture("tools", kToolsPrefix, pName)
end oxtbToolsImage

command oxtbToolsPictures
   local tLine, tButton, tIcon, tProp, tMenu, tShapeIcon
   set the lineDelimiter to "|"
   set the itemDelimiter to comma
   repeat for each line tLine in kObjectTools
      oxtbToolPictures item 1 of tLine, item 2 of tLine, item 2 of tLine & "-hover"
   end repeat
   repeat for each line tLine in kChoiceTools
      oxtbToolPictures item 1 of tLine, item 2 of tLine, item 2 of tLine & "-on"
   end repeat
   -- each shape menu shows the picture of the shape chosen; its hilited
   -- picture was one for every shape, so it is none and the shape shows
   repeat for each line tLine in kShapeMenus
      if there is no button id (item 1 of tLine) of card 1 of stack kToolsStack then next repeat
      put the long id of button id (item 1 of tLine) of card 1 of stack kToolsStack into tButton
      put oxtbToolsImage(item 3 of tLine) into tIcon
      if tIcon is 0 then next repeat
      put item 2 of tLine into tProp
      put the tProp of tButton into tShapeIcon
      if tShapeIcon is not an integer or tShapeIcon is 0 then next repeat
      if the icon of tButton is tShapeIcon then set the icon of tButton to tIcon
      set the tProp of tButton to tIcon
      put true into tMenu[item 1 of tLine]
   end repeat
   repeat for each key tButton in tMenu
      set the hiliteIcon of button id tButton of card 1 of stack kToolsStack to 0
   end repeat
end oxtbToolsPictures

-- Button pId shows pictures pIcon and, hilited, pHilite: its icon and
-- hilited icon where it had one, and the custom properties the palette
-- takes them from. A button whose pictures are not both there keeps its own.
private command oxtbToolPictures pId, pIcon, pHilite
   local tButton, tIcon, tHilite, tProp
   if there is no button id pId of card 1 of stack kToolsStack then exit oxtbToolPictures
   put the long id of button id pId of card 1 of stack kToolsStack into tButton
   put oxtbToolsImage(pIcon) into tIcon
   put oxtbToolsImage(pHilite) into tHilite
   if tIcon is 0 or tHilite is 0 then exit oxtbToolPictures
   if the icon of tButton is not 0 then set the icon of tButton to tIcon
   if the hiliteIcon of tButton is not 0 then set the hiliteIcon of tButton to tHilite
   repeat for each item tProp in kIconProps
      if the tProp of tButton is an integer and the tProp of tButton is not 0 then set the tProp of tButton to tIcon
   end repeat
   repeat for each item tProp in kHiliteProps
      if the tProp of tButton is an integer and the tProp of tButton is not 0 then set the tProp of tButton to tHilite
   end repeat
end oxtbToolPictures
