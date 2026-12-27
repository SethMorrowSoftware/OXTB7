script "revfrontscriptlibrary"

on revLoadLibrary
   if the target is not me then
      pass "revLoadLibrary"
   end if	
   insert the script of me into front
end revLoadLibrary

on revUnloadLibrary
	if the target is not me then
		pass "revUnloadLibrary"
	end if	
   remove the script of me from front
end revUnloadLibrary

global gREVStackStatus
global gREVSuppressMessages
global gREVSuppressMessages
local lRefreshAOTimerID

-- MW-2010-12-16: [[ Bug 9217 ]] Refactored from the backscript so that
--   we are able to handle a 'quit' event when the debugger is active.
on appleEvent p1, p2, p3
   if p1 & p2 is "aevtquit" then
      if the mode of stack "answer dialog" is not 0 then exit to top -- dialog on screen
      
      -- Make sure the debugger is terminated
      revDebuggerStop
      
      send "revHandleAppleEventQuit" to me in 10 millisecs
      exit appleEvent
   end if
   
   pass appleEvent
end appleEvent

on saveStackRequest
   
   global gREVMessageDispatch
   repeat for each line l in gREVMessageDispatch["revSaveStackRequest"]
      send "revSaveStackRequest" to this cd of stack l
   end repeat
   
   local tStackName
   put the short name of the owner of the target into tStackName
   revCheckScriptSaved tStackName
   
   put empty into gREVStackStatus[revTargetStack(the target)]
   if "id 1230" is in the frontScripts and "revTools" is in the frontScripts then
      select empty
      send "revSetMarkers true" to btn "revReshape" of stack "revTools"
      remove script of btn "revReshape" of stack "revTools" from front
   end if
   
   # OK-2008-03-14 : Bug 5890. Added global variable to work around the problem that 
   # passing this message to metacard can prevent the revSave command finishing its
   # execution, leading to stacks not being saved and the save dialog lingering.
   global gREVAllowSaveStackRequest
   
   if (not gREVSuppressMessages or (gREVSuppressMessages and revOKTarget())) or gREVAllowSaveStackRequest then 
      pass saveStackRequest
   else 
      pass saveStackRequest to metaCard
   end if
end saveStackRequest

on nameChanged pOldname, pNewName, pTarget
   global gREVSuppressMessages, gREVMessageDispatch, gREVStackName
   
   if revTargetStack(the target) is "answer dialog" then pass nameChanged
   
   local tTarget
   lock screen
   if pTarget is not empty then put pTarget into tTarget
   else put the long id of the target into tTarget
   if word 1 of tTarget is "stack" 
   then replace comma with "_" in pNewName--engine seems to do this
   
   local tPalettes
   put revPalettesList() into tPalettes
   set the wholeMatches to true
   
   local tLinkedObjects
   repeat for each line l in tPalettes
      if word 1 of tTarget is "stack" and the cREVLinked of stack l is not empty then
         put empty into tLinkedObjects
         local tObject, tSkip
         repeat for each line m in the cREVLinked of stack l
            put m into tObject
            put 0 into tSkip
            local tWordOffset, tStackOffset, tStackName
            repeat 2 times
               put wordOffset("stack", tObject, tSkip) into tWordOffset
               if tWordOffset = 0 then exit repeat
               add tSkip to tWordOffset
               add tWordOffset to tSkip
               put tWordOffset + 1 into tStackOffset
               put char 2 to -2 of word tStackOffset of tObject into tStackName
               if tStackName is pOldName then
                  put quote&pNewName&quote into word tStackOffset of tObject
                  exit repeat
               end if
            end repeat
            put tObject & cr after tLinkedObjects
         end repeat
         delete last char of tLinkedObjects
         set the cREVLinked of stack l to tLinkedObjects
      end if
      
      local tObjects
      if the cREVLinked of stack l is not empty
      then put the cREVLinked of stack l into tObjects
      else put (the selobj) into tObjects
      
      # LG-2008-03-17
      # Bug 6092
      # It is possible that the object tObjects refers to may have been
      # deleted if messages are locked.
      if tObjects is empty or there is a tObjects then                  # LG 2008-08-13, Bug 6694
         set the title of stack l to revPaletteTitle(tObjects) 
         send "revUpdatePalette" to this cd of stack l
      end if 
   end repeat
   
   # OK-2008-03-11 : Update the script editor so that the object's new name is displayed.
   put the long id of the target into tTarget
   send "revSEObjectNameChanged tTarget, pOldName, pNewName" to revScriptEditorMain()
   
   if pNewName is empty and word 1 of tTarget is "stack" then
      lock messages
      set the name of tTarget to pOldName
      put pOldName into pNewName
      unlock messages
   end if
   
   repeat for each line l in gREVMessageDispatch["revNameChanged"]
      send "revNameChanged pNewName, pOldName" to this cd of stack l
   end repeat
   
   --if name is empty need to match id
   if pOldName is empty
   then put word 1 to 3 of tTarget into pOldName
   
   --update Application Overview global variables/custom properties with new name
   if word 1 of tTarget is "stack" and pOldName is gREVStackName then
      --stack name has changed
      put pNewName into gREVStackName
   end if
   
   local tTargetStack
   put revTargetStack(tTarget) into tTargetStack
   
   local tHCAddressing
   put the hcAddressing of stack tTargetStack into tHCAddressing
   set the hcAddressing of stack tTargetStack to false
   send "revNameChanged the long id of tTarget, pOldName, pNewName" to stack "revApplicationOverview"
   set the hcAddressing of stack tTargetStack to tHCAddressing
   
   if word 1 of tTarget is "stack" then
      -- OK-2007-06-28: Bug 5040
      send "revUpdateActiveStack pOldName, pNewName" to stack "Message Box"
      
      --    --update active stack in Message Box
      --    if the cREVLockedToStack of stack "Message Box" then
      --      if the cREVLinkedStack of stack "Message Box" is pOldName then
      --        put the defaultStack into tDefaultStack
      --        set the defaultStack to "Message Box"
      --        set the cREVLinkedStack of stack "Message Box" to pNewName
      --        set the cREVActiveStack of stack "Message Box" to pNewName
      --        if the short name of this cd is among the items of "Single Line,Multiple Lines" then
      --          
      --          set the label of btn "Open Stacks" to pNewName
      --          send "revSetLabelSize" to stack "Message Box"
      --        end if
      --        set the defaultStack to tDefaultStack
      --      end if
      --    else
      --      revSetActiveStacks
      --    end if
   end if
   unlock screen
   if not gREVSuppressMessages or (gREVSuppressMessages and revOKTarget()) then pass nameChanged
end nameChanged

on idChanged pOldId, pNewId
   global gREVSuppressMessages
   
   global gREVMessageDispatch
   repeat for each line l in gREVMessageDispatch["revIdChanged"]
      send "revIdChanged pOldId, pNewId" to this cd of stack l
   end repeat
   
   local tObject
   put the long id of the target into tObject
   send "revSEObjectIdChanged tObject, pOldId, pNewId" to revScriptEditorMain()
   
   if not gREVSuppressMessages or (gREVSuppressMessages and revOKTarget()) then
      pass idChanged
   end if
end idChanged

# OK-2008-04-11 : New script editor changes
on mainstackChanged pOldStackName, pNewStackName
   local tStack
   put the long id of the target into tStack
   
   send "revSEMainstackChanged tStack, pOldStackName, pNewStackName" to revScriptEditorMain()
   pass mainstackChanged
end mainstackChanged

// PM-2015-10-02: [[ Bug 13588 ]] Make sure the insertion point is the correct one
on setCursorAtLoc pAt, pEditor
   if pAt is not empty then
      put item 1 of pAt into tLine
      put item 2 of pAt into tCol
      put the currentCard of stack pEditor into tCard
      select after char tCol of line tLine of fld "Script" of group "Editor" of card tCard of stack pEditor
   end if
end setCursorAtLoc


on editScript pObject, pAt
   local tResult
   _editScriptNew pObject
   put the result into tResult 
   if tResult is "pass" then
      pass editScript
   end if
   put revScriptEditor(pObject)  into tEditor
   send "setCursorAtLoc pAt, tEditor" to me in 0 seconds
end editScript


private command _editScriptNew pObject
   # First obtain a correct object reference. The reason for this is edit group mode
   local tObject
   put revRuggedId(pObject) into tObject
   
   # OK-2008-08-19 : Bug 6957
   # Dispatch the "revEditScript" message to any plugins that require it.
   global gREVMessageDispatch
   repeat for each line tPlugin in gREVMessageDispatch["revEditScript"]
      try
         send "revEditScript tObject" to this card of stack tPlugin
      end try
   end repeat
   
   # Search for existing editor first.
   local tExistingEditor
   put revScriptEditor(tObject) into tExistingEditor
   if tExistingEditor is not empty then
      revGoScriptEditor the long id of stack tExistingEditor
      send "revSESetCurrentObject tObject" to stack tExistingEditor
      exit _editScriptNew
   end if
   
   # MW-2012-02-21: If we are editing the "Template Stack" behavior then we create a new
   #   window in 'special' mode.
   if revRuggedId(the long id of button "Template Stack" of stack "revNewScriptEditor") is tObject then
      revEditScriptInNewWindow pObject, true
      exit _editScriptNew
   end if
   
   # If the preference is to use tabs, then we find the topmost script editor
   # and add the specified object as a tab to it.
   local tUseTabs
   
   local tUseTabsString
   put "useTabs" into tUseTabsString
   
   send "revSEGetPreference tUseTabsString" to revScriptEditorMain()
   put the result into tUseTabs
   
   if tUseTabs then
      local tEditor
      put revTopMostScriptEditor() into tEditor
      
      # Do not allow a script editor to edit its own objects, force a new window
      # this makes debugging the script editor easier.
      local tStack
      put revTargetStack(tObject) into tStack
      if tEditor is empty then
         revEditScriptInNewWindow pObject
      else if tStack is the short name of tEditor then
         revEditScriptInNewWindow pObject
      else
         # OK-2008-07-24 : Use call instead of send here to prevent problems with the defaultStack changing.
         # Specifically this fixes an issue when debugging, if the user steps into a handler located in a script that
         # is not being edited, the script gets added to the editor, which causes the the defaultStack to change
         # and potentially breaks the debug being run in the debugger.
         call "revSEAddTargetObject tObject" to tEditor
         call "revSESetCurrentObject tObject" to tEditor
         revGoScriptEditor tEditor
      end if
   else
      # If the preference is not to use tabs, then we create a new script editor for the object.
      revEditScriptInNewWindow tObject
   end if
end _editScriptNew




on resumeStack
   global gREVScriptEdit
   put true into gREVScriptEdit
   
   revSetActiveStacks
   if the mode of stack "revAnimation" is not 0 then
      lock screen
      send "preOpenCard" to cd 1 of stack "revAnimation"
      unlock screen
   end if
   
   global gREVMessageDispatch
   repeat for each line l in gREVMessageDispatch["revResumeStack"]
      send "revResumeStack" to this cd of stack l
   end repeat
   
   if not gREVSuppressMessages or (gREVSuppressMessages and revOKTarget()) then pass resumeStack
end resumeStack

on suspendStack
   global gREVScriptEdit, gREVBuildingPaletteExemption
   --suspendStack sent during the palette building process
   --it doesn't count then for selecting the background
   if not gREVBuildingPaletteExemption then put false into gREVScriptEdit
   --revIDESuspendStackFront
   if not gREVSuppressMessages or (gREVSuppressMessages and revOKTarget()) then
      pass suspendStack
   end if
end suspendStack

on newStack
   send "revSetActiveStacks" to me in 10 milliseconds
   if not gREVSuppressMessages or (gREVSuppressMessages and revOKTarget()) then 
      pass newStack
   end if
end newStack

on revSetActiveStacks
   global gREVShutdown
   --update the topmost stack the message box is operating on if applicable
   switch
      case the mode of stack "Message Box" is 0
      case the cREVLockedtoStack of stack "Message Box"
      case the cREVDebugMode of stack "Message Box"
         --exit criteria
         break
      default
         if the short name of this cd of stack "Message Box" is among the items of "Single Line,Multiple Lines" then
            set the cREVActiveStack of stack "Message Box" to the short name of the topStack
            send "menuPick the short name of the topStack" to btn "Open Stacks" of this cd of stack "Message Box"
         end if
         break
   end switch
   if the mode of stack "revdbquerysetup" is not 0 \
         and not the editBg of stack "revdbquerysetup" \
         and not gREVShutdown
   then send "revRefresh" to this cd of stack "revdbquerysetup"
   send "revUpdatePaletteStack" to stack "revBackScriptLibrary" in 100 milliseconds
   
   -- Update the simulate button as appropriate
   try
      revIDEDeployUpdate
   end try
end revSetActiveStacks


# OK-2008-03-27 : Bug 6229. Refactored to allow a target to be passed to the 
# handler that deals with the opening of new stacks.
on preOpenStack
   revIDEHandleNewStack the long id of the target

   try
      oxtbInspectorSections the long id of the target
   end try
   try
      oxtbInspectorLinkLabel the long id of the target
   end try
   try
      oxtbInspectorEffectsColors the long id of the target, the systemAppearance is "dark"
   end try
   try
      oxtbInspectorDarkIcons the long id of the target, the systemAppearance is "dark"
   end try
   try
      oxtbBrowserDarkIcons the long id of the target, the systemAppearance is "dark"
   end try
   try
      oxtbDarkStackWords the long id of the target, the systemAppearance is "dark"
   end try
   try
      oxtbDarkMessageFields the long id of the target, the systemAppearance is "dark"
   end try
   try
      oxtbDarkErrorGrid the long id of the target, the systemAppearance is "dark"
   end try
   try
      oxtbStandaloneNames the long id of the target
   end try
   -- OXTB7: a stack being made at its own size at any Interface size
   -- (libraries/oxtbtoolbar.livecodescript)
   try
      dispatch "oxtbInterfaceStackScale" to stack "oxtbToolbar" with the long id of the target
   end try

   local tScaleFactor
   put the cREVGeneral["scalefactor"] of this stack into tScaleFactor
   if tScaleFactor is a number and tScaleFactor is not 1 then
      set the scalefactor of this stack to tScaleFactor
   end if 
  
   # CW-2015-10-05: [[ Bug 16079 ] Activate breakpoints now in case there are any in preOpenStack handlers

   local tTarget
   put the long id of the target into tTarget
   if tTarget is not the long id of me then
      local tStack
      put revTargetStack(tTarget) into tStack
      if revDebuggerEnabled() then
         revDebuggerActivateBreakpoints the long id of stack tStack
      end if
   end if
   
   if not gREVSuppressMessages or (gREVSuppressMessages and revOKTarget()) then pass preOpenStack
end preOpenStack

# OXTB7: the Inspector's Section menu, as in LiveCode 7.1.4. OXT Lite 7 hid
# it (button "Section" of background "revBackdrop") and put a row of nine
# icons (group "sectionTabs") in its place, one for each of a stack's
# sections, whatever was selected. So the panes only a control has
# (Graphic Effects, Icons & Border, Geometry, Contents, Table and more)
# could not be reached at all. revUpdateTabs still fills the menu with the
# sections of the object inspected (revPopulateSectionMenu), so showing it
# again and hiding the icons gives every pane back. In memory only, on each
# inspector (the template and its clones, "revPropertyPalette <n>") as it
# opens: revpalette.rev is not changed.
command oxtbInspectorSections pTarget
   local tStack
   if word 1 of pTarget is "stack" then
      put the short name of pTarget into tStack
   else
      put the short name of the owner of pTarget into tStack
   end if
   if not (tStack is "revTemplatePalette" or tStack begins with "revPropertyPalette") then exit oxtbInspectorSections
   if there is a background "revBackdrop" of stack tStack then
      if there is a group "sectionTabs" of background "revBackdrop" of stack tStack then
         set the visible of group "sectionTabs" of background "revBackdrop" of stack tStack to false
      end if
      if there is a button "Section" of background "revBackdrop" of stack tStack then
         set the visible of button "Section" of background "revBackdrop" of stack tStack to true
      end if
   end if
end oxtbInspectorSections

# OXTB7: a stack's Colors & Patterns pane, Link Properties: the label of
# its "Underline links" box read "Inderline" on Linux, and lost as much on
# Windows. The label (field "underlineLinks" of card "revColorsStack") is
# right-aligned in a field 63 pixels wide, 16 of them margins, and
# "Underline" is wider than the 47 left in every font but macOS's. The
# field is made wider to its left, where the pane has nothing: its words
# end where they did, so with macOS's fonts nothing moves. Only a field
# that is where the stack was saved with it is moved. In memory only, on
# each inspector as it opens, as oxtbInspectorSections.
constant kOxtbLinkLabelSaved = "42,479,105,499"
constant kOxtbLinkLabelWide = "12,479,105,499"

command oxtbInspectorLinkLabel pTarget
   local tStack
   if word 1 of pTarget is "stack" then
      put the short name of pTarget into tStack
   else
      put the short name of the owner of pTarget into tStack
   end if
   if not (tStack is "revTemplatePalette" or tStack begins with "revPropertyPalette") then exit oxtbInspectorLinkLabel
   if there is not a card "revColorsStack" of stack tStack then exit oxtbInspectorLinkLabel
   if there is not a field "underlineLinks" of card "revColorsStack" of stack tStack then exit oxtbInspectorLinkLabel
   if the rect of field "underlineLinks" of card "revColorsStack" of stack tStack is not kOxtbLinkLabelSaved then exit oxtbInspectorLinkLabel
   set the rect of field "underlineLinks" of card "revColorsStack" of stack tStack to kOxtbLinkLabelWide
end oxtbInspectorLinkLabel

# OXTB7: the Graphic Effects pane's list of effects (group "Effect Select"
# of card "revGraphicEffects") in a dark IDE. It was saved for a light
# one: a white panel at blendLevel 60 and a light blue bar under the
# selected effect, both under the IDE's words, which are white while the
# IDE is dark. So the list was white words on grey and the selected one
# white on light blue, which could not be read. While the IDE is dark the
# panel is darker (blendLevel 88) and the bar is the desktop's selection
# colour (the global hiliteColor), as every other list's; while it is light
# they are what the stack was saved with. In memory only, on each
# inspector as it opens, as oxtbInspectorSections.
command oxtbInspectorEffectsColors pTarget, pDark
   local tStack, tGroup, tHilite
   if word 1 of pTarget is "stack" then
      put the short name of pTarget into tStack
   else
      put the short name of the owner of pTarget into tStack
   end if
   if not (tStack is "revTemplatePalette" or tStack begins with "revPropertyPalette") then exit oxtbInspectorEffectsColors
   if there is not a group "Effect Select" of card "revGraphicEffects" of stack tStack then exit oxtbInspectorEffectsColors
   put the long id of group "Effect Select" of card "revGraphicEffects" of stack tStack into tGroup
   if pDark then
      set the blendLevel of graphic "background" of tGroup to 88
      -- (a light one, as macOS gives in dark mode, would be under the
      -- IDE's white words again: a darker blue of the same kind then)
      put the hiliteColor into tHilite
      if the number of items of tHilite is 3 and \
            299 * item 1 of tHilite + 587 * item 2 of tHilite + 114 * item 3 of tHilite > 127500 then
         put "52,97,153" into tHilite
      end if
      set the backColor of graphic "selection" of tGroup to tHilite
   else
      set the blendLevel of graphic "background" of tGroup to 60
      set the backColor of graphic "selection" of tGroup to "181,213,255"
   end if
end oxtbInspectorEffectsColors

# OXTB7: three of the Inspector's icons were drawn dark for a light IDE:
# the grid of the Contents and Custom Properties panes' table buttons
# (black: revIcons' image 202672, "table.gif"), the Text Formatting pane's
# Center (dark blue lines: 200451, "centrealign.gif") and the arrows of the
# Geometry pane's four object menus (black: 200888, "miniarrow.gif"). On
# the dark buttons of a dark IDE they could not be seen (the screenshot
# tour's ICON check, tools/ci/ui-tour.livecodescript). While the IDE is
# dark, each inspector has a light copy of each (oxtbLightIcon) with the
# same id, in an invisible group "oxtbDarkIcons" of the card it opens on.
# The engine looks for a button's icon in the button's own stack before
# any other (MCObject::resolveimage), so every button of the inspector
# that names the icon shows the copy, also when the pane's script sets
# it again (revResetIcons, as each object is inspected). While it is
# light, the copies are deleted and the buttons show revIcons' own. In
# memory only, on each inspector as it opens, as oxtbInspectorSections:
# revpalette.rev and revIcons are not changed, and a user's stack that
# uses these icons sees revIcons' own. (The work is oxtbDarkIconsMake's,
# with messages locked and the inspector the defaultStack, where create
# puts the copies.)
constant kOxtbDarkIcons = "202672,200451,200888"

command oxtbInspectorDarkIcons pTarget, pDark
   local tStack, tDefault, tLocked, tError
   if word 1 of pTarget is "stack" then
      put the short name of pTarget into tStack
   else
      put the short name of the owner of pTarget into tStack
   end if
   if not (tStack is "revTemplatePalette" or tStack begins with "revPropertyPalette") then exit oxtbInspectorDarkIcons
   put the lockMessages into tLocked
   put the defaultStack into tDefault
   set the lockMessages to true
   set the defaultStack to tStack
   try
      oxtbDarkIconsMake tStack, pDark
   catch tError
   end try
   set the defaultStack to tDefault
   set the lockMessages to tLocked
   if tError is not empty then throw tError
end oxtbInspectorDarkIcons

-- the light pictures made so far, each by its icon's id: made once
local sOxtbLightIcons

command oxtbDarkIconsMake pStack, pDark, pIcons
   local tChanged, tGroup, tCopy, tOriginal, tButton, tCards, tButtons, tIcon, tError, c, b
   if pIcons is empty then put kOxtbDarkIcons into pIcons
   repeat for each item tIcon in pIcons
      put oxtbDarkIconCopy(pStack, tIcon) into tCopy
      if pDark and tCopy is empty then
         if there is not a stack "revIcons" then exit repeat
         if there is not an image id tIcon of stack "revIcons" then next repeat
         put the long id of image id tIcon of stack "revIcons" into tOriginal
         if tGroup is empty then
            create invisible group "oxtbDarkIcons"
            put it into tGroup
         end if
         create invisible image ("oxtbDarkIcon" && tIcon) in tGroup
         put it into tCopy
         set the width of tCopy to the width of tOriginal
         set the height of tCopy to the height of tOriginal
         set the topLeft of tCopy to 0,0
         if sOxtbLightIcons[tIcon] is empty then put oxtbLightIcon(the imageData of tOriginal) into sOxtbLightIcons[tIcon]
         set the imageData of tCopy to sOxtbLightIcons[tIcon]
         set the alphaData of tCopy to the alphaData of tOriginal
         try
            set the id of tCopy to tIcon
            put tIcon & comma after tChanged
         catch tError
            -- (an object of the inspector has the id: it keeps revIcons')
            delete tCopy
         end try
      else if not pDark and tCopy is not empty then
         put the long id of the owner of tCopy into tGroup
         delete tCopy
         if the number of controls of tGroup is 0 then delete tGroup
         put empty into tGroup
         put tIcon & comma after tChanged
      end if
   end repeat
   -- each button of each card (a background's on each card it is on)
   -- that has already found its picture finds it again
   if tChanged is not empty then
      put the number of cards of stack pStack into tCards
      repeat with c = 1 to tCards
         put the number of buttons of card c of stack pStack into tButtons
         repeat with b = 1 to tButtons
            put the long id of button b of card c of stack pStack into tButton
            get the icon of tButton
            if it is among the items of tChanged then
               set the icon of tButton to 0
               set the icon of tButton to it
            end if
            get the hilitedIcon of tButton
            if it is among the items of tChanged then
               set the hilitedIcon of tButton to 0
               set the hilitedIcon of tButton to it
            end if
            get the armedIcon of tButton
            if it is among the items of tChanged then
               set the armedIcon of tButton to 0
               set the armedIcon of tButton to it
            end if
            get the visitedIcon of tButton
            if it is among the items of tChanged then
               set the visitedIcon of tButton to 0
               set the visitedIcon of tButton to it
            end if
         end repeat
      end repeat
   end if
end oxtbDarkIconsMake

# OXTB7: the Application Browser's list draws a picture before each line:
# a stack's, a substack's, the audio and video clips' and the triangles
# that open a stack's line. They are revIcons' images, drawn in dark greys
# for a light list, named in the list's htmlText by their ids; on the dark
# list of a dark IDE they could hardly be seen. While the IDE is dark the
# browser has a light copy of each with the same id, as the inspector has
# of its icons (oxtbInspectorDarkIcons): the engine looks for an image in
# the field's own stack first. While it is light the copies are deleted.
# In memory only, as the browser opens. The pictures are the ones the
# browser's stack names in its custom properties (cMainStackIcon,
# cCardIcon, ...), where revIcons has them; one that is the browser's own
# image keeps its id and is left.
function oxtbBrowserIcons pStack
   local tKey, tIcon, tIcons
   if there is not a stack "revIcons" then return empty
   repeat for each line tKey in the customKeys of stack pStack
      if not (tKey ends with "Icon") then next repeat
      put the tKey of stack pStack into tIcon
      if tIcon is not an integer or tIcon is among the items of tIcons then next repeat
      if there is an image id tIcon of stack "revIcons" then put tIcon & comma after tIcons
   end repeat
   return char 1 to -2 of tIcons
end oxtbBrowserIcons

command oxtbBrowserDarkIcons pTarget, pDark
   local tStack, tDefault, tLocked, tError
   if word 1 of pTarget is "stack" then
      put the short name of pTarget into tStack
   else
      put the short name of the owner of pTarget into tStack
   end if
   if tStack is not "revApplicationOverview" then exit oxtbBrowserDarkIcons
   put the lockMessages into tLocked
   put the defaultStack into tDefault
   set the lockMessages to true
   set the defaultStack to tStack
   try
      get oxtbBrowserIcons(tStack)
      if it is not empty then oxtbDarkIconsMake tStack, pDark, it
   catch tError
   end try
   set the defaultStack to tDefault
   set the lockMessages to tLocked
   if tError is not empty then throw tError
end oxtbBrowserDarkIcons

# OXTB7: the arrows of the Script Editor's Undo and Redo, and of its Step
# Into, Step Over and Step Out while a script is debugged, are dark blue,
# with black lines beside the three steps' (revIcons' images 205006, 205007,
# 205002, 205001 and 205000), for a light IDE. In a dark one they were hard
# to see and the lines not at all. While the IDE is dark each new Script
# Editor has a light copy of each, as the inspector has of its icons
# (oxtbInspectorDarkIcons). revEditScriptInNewWindow sends this: the engine
# sends no preOpenStack for the window, which is open, unseen, from its
# clone on.
constant kOxtbEditorIcons = "205006,205007,205002,205001,205000"

command oxtbEditorDarkIcons pEditor, pDark
   local tDefault, tLocked, tError
   put the lockMessages into tLocked
   put the defaultStack into tDefault
   set the lockMessages to true
   set the defaultStack to the short name of pEditor
   try
      oxtbDarkIconsMake the short name of pEditor, pDark, kOxtbEditorIcons
   catch tError
   end try
   set the defaultStack to tDefault
   set the lockMessages to tLocked
   if tError is not empty then throw tError
end oxtbEditorDarkIcons

# OXTB7: the long id of pStack's light copy of icon pIcon
# (oxtbInspectorDarkIcons), or empty: an image of that id in pStack, in
# the group "oxtbDarkIcons"
function oxtbDarkIconCopy pStack, pIcon
   local tImage
   if there is not an image id pIcon of stack pStack then return empty
   put the long id of image id pIcon of stack pStack into tImage
   if word 1 of the long id of the owner of tImage is not "group" then return empty
   if the short name of the owner of tImage is not "oxtbDarkIcons" then return empty
   return tImage
end oxtbDarkIconCopy

# OXTB7: pData (an imageData) with each pixel darker than middle grey made
# as light as it was dark: its lightness L (of HSL) becomes 1 - L, its hue
# and saturation kept, which adding 255 - (its brightest channel + its
# darkest) to each channel does. Black is near white, dark blue a light
# blue; lighter pixels are as they were.
function oxtbLightIcon pData
   local tOut, tRed, tGreen, tBlue, tMost, tLeast, tMore, i
   repeat with i = 1 to the number of bytes of pData - 3 step 4
      put byteToNum(byte i + 1 of pData) into tRed
      put byteToNum(byte i + 2 of pData) into tGreen
      put byteToNum(byte i + 3 of pData) into tBlue
      put max(tRed, tGreen, tBlue) into tMost
      put min(tRed, tGreen, tBlue) into tLeast
      if tMost + tLeast < 255 then
         put 255 - tMost - tLeast into tMore
         add tMore to tRed
         add tMore to tGreen
         add tMore to tBlue
      end if
      put byte i of pData & numToByte(tRed) & numToByte(tGreen) & numToByte(tBlue) after tOut
   end repeat
   return tOut
end oxtbLightIcon

# OXTB7: IDE windows that set their own words black (Edit > Replicate...,
# the window a script error opens with Script Debug Mode off, and the
# Inspector's Change Case...) drew them black on the dark window of a dark
# desktop theme, where they could not be read. While the IDE is dark,
# these stacks take the theme's words: their foregroundColor (and so their
# textColor) is emptied as they open. Only these: other IDE stacks that set
# black words draw them on white (the rulers) or have none. In a light IDE
# they keep their black words. In memory only, as oxtbInspectorSections;
# the stacks are not changed.
constant kOxtbDarkWordsStacks = "revReplicate,revErrorDisplay,revChangeCase"

command oxtbDarkStackWords pTarget, pDark
   local tColour
   if pDark is not true then exit oxtbDarkStackWords
   if word 1 of pTarget is "card" then put the long id of the owner of pTarget into pTarget
   if word 1 of pTarget is not "stack" then exit oxtbDarkStackWords
   if the short name of pTarget is not among the items of kOxtbDarkWordsStacks then exit oxtbDarkStackWords
   if not (the effective filename of pTarget begins with revEnvironmentToolsetPath() & slash) then exit oxtbDarkStackWords
   if the backgroundColor of pTarget is not empty then exit oxtbDarkStackWords
   put the foregroundColor of pTarget into tColour
   if tColour is "black" or tColour is "0,0,0" or tColour is "#000000" then
      set the foregroundColor of pTarget to empty
   end if
end oxtbDarkStackWords

# OXTB7: the Message Box's Multiple Lines card fills its two fields (the
# lines typed and their result) white, where the Single Line card's are
# not filled, so in a dark IDE they were two white boxes in a dark window.
# While the IDE is dark, they take the theme's field colours, as the box's
# other cards' lists do: their backgroundColor, white as saved, is emptied
# as the box opens. In memory only, as oxtbDarkStackWords; in a light IDE
# they are white as before, and a user's stack of the same name is left.
constant kOxtbMessageFields = "Message Field,Results"

command oxtbDarkMessageFields pTarget, pDark
   local tCard, tName, tField, tColour
   if pDark is not true then exit oxtbDarkMessageFields
   if word 1 of pTarget is "card" then put the long id of the owner of pTarget into pTarget
   if word 1 of pTarget is not "stack" then exit oxtbDarkMessageFields
   if the short name of pTarget is not "Message Box" then exit oxtbDarkMessageFields
   if not (the effective filename of pTarget begins with revEnvironmentToolsetPath() & slash) then exit oxtbDarkMessageFields
   if there is not a card "Multiple Lines" of pTarget then exit oxtbDarkMessageFields
   put the long id of card "Multiple Lines" of pTarget into tCard
   repeat for each item tName in kOxtbMessageFields
      if there is not a field tName of tCard then next repeat
      put the long id of field tName of tCard into tField
      put the backgroundColor of tField into tColour
      if tColour is "255,255,255" or tColour is "white" or tColour is "#FFFFFF" then
         set the backgroundColor of tField to empty
      end if
   end repeat
end oxtbDarkMessageFields

# OXTB7: the script error window's list draws a line between its two
# columns (its vGrid) in its borderColor, saved as 220,220,220: on the
# light theme's grey, as light as the field, but a bright line in a dark
# IDE. While the IDE is dark the line is a grey a little lighter than the
# dark theme's field, as it is a little lighter than the light theme's.
# In memory only, as oxtbDarkMessageFields; a light IDE draws it as
# before, and a user's stack of the same name is left.
constant kOxtbErrorGrid = "220,220,220"
constant kOxtbDarkErrorGrid = "64,64,64"

command oxtbDarkErrorGrid pTarget, pDark
   local tField
   if pDark is not true then exit oxtbDarkErrorGrid
   if word 1 of pTarget is "card" then put the long id of the owner of pTarget into pTarget
   if word 1 of pTarget is not "stack" then exit oxtbDarkErrorGrid
   if the short name of pTarget is not "revErrorDisplay" then exit oxtbDarkErrorGrid
   if not (the effective filename of pTarget begins with revEnvironmentToolsetPath() & slash) then exit oxtbDarkErrorGrid
   if there is not a field "Error" of card 1 of pTarget then exit oxtbDarkErrorGrid
   put the long id of field "Error" of card 1 of pTarget into tField
   if the borderColor of tField is kOxtbErrorGrid then
      set the borderColor of tField to kOxtbDarkErrorGrid
   end if
end oxtbDarkErrorGrid

# OXTB7: the Standalone Settings name macOS as Apple has since 2016: its
# tab says "macOS" (it said "OS X") and its build targets "macOS x86-64"
# and so on ("MacOSX x86-64"). Each tab's label is its words, and the
# window's title names the pane by its tab's label (patch_stacks.py), so
# the title says "Linux" and "macOS" where it said "Unix" and "OS X". The
# names, which the settings a stack keeps and the builder read, are as
# they were. In memory only, as oxtbInspectorSections; the stack is not
# changed.
constant kOxtbMacTargets = "MacOSX PowerPC-32,MacOSX x86-32,MacOSX x86-64,MacOSX arm64"

command oxtbStandaloneNames pTarget
   local tTabs, tCard
   if word 1 of pTarget is "card" then put the long id of the owner of pTarget into pTarget
   if word 1 of pTarget is not "stack" or the short name of pTarget is not "revStandaloneSettings" then exit oxtbStandaloneNames
   if not (the effective filename of pTarget begins with revEnvironmentToolsetPath() & slash) then exit oxtbStandaloneNames
   if there is not a group "cards" of card 1 of pTarget then exit oxtbStandaloneNames
   put the long id of group "cards" of card 1 of pTarget into tTabs
   repeat with i = 1 to the number of buttons of tTabs
      if the label of button i of tTabs is empty then set the label of button i of tTabs to the short name of button i of tTabs
   end repeat
   if there is a button "OS X" of tTabs then set the label of button "OS X" of tTabs to "macOS"
   if there is not a card "OS X" of pTarget then exit oxtbStandaloneNames
   put the long id of card "OS X" of pTarget into tCard
   repeat for each item tName in kOxtbMacTargets
      if there is a button tName of tCard then set the label of button tName of tCard to "macOS" && word 2 of tName
   end repeat
end oxtbStandaloneNames

# OXTB7: the Standalone Settings' BSD, SteamOS and Haiku panes (OXT Lite
# 7's) had no "Build for:" before their targets, as the other panes have:
# BSD's and SteamOS's label was empty, and Haiku's pane had none. And each
# pane shows a target only when this download has its engine, so on Linux
# the BSD and Haiku panes showed nothing to tick, and no word why. Once
# such a pane is open (after its preOpenCard, which shows its targets), its
# label says "Build for:", and while it shows no target a note says that
# this download has no engine for it, and where to read how to add one. In
# memory only, as oxtbStandaloneNames; the stack is not changed.
constant kOxtbTargetPanes = "BSD,SteamOS,Haiku"
constant kOxtbTargetPlatforms = "FreeBSD,SteamOS,Haiku"

-- pTarget: the card that opened
command oxtbStandaloneTargets pTarget
   local tStack, tPane, tGroup, tLabel, tNote, tShown, tPlatform, tModel, tRect
   if word 1 of pTarget is not "card" then exit oxtbStandaloneTargets
   put the long id of pTarget into pTarget
   put the long id of the owner of pTarget into tStack
   if word 1 of tStack is not "stack" or the short name of tStack is not "revStandaloneSettings" then exit oxtbStandaloneTargets
   if not (the effective filename of tStack begins with revEnvironmentToolsetPath() & slash) then exit oxtbStandaloneTargets
   put the short name of pTarget into tPane
   if tPane is not among the items of kOxtbTargetPanes then exit oxtbStandaloneTargets
   if there is not a group (tPane & "Flavors") of pTarget then exit oxtbStandaloneTargets
   if the long id of this card of tStack is not pTarget then exit oxtbStandaloneTargets
   put item (itemOffset(tPane, kOxtbTargetPanes)) of kOxtbTargetPlatforms into tPlatform
   put the long id of group (tPane & "Flavors") of pTarget into tGroup
   -- the label the Linux pane has, as the model (BSD's and SteamOS's have
   -- no words and no margins, so words put in them would be cut)
   if there is a card "UNIX" of tStack and there is a group "Flavors" of card "UNIX" of tStack \
         and there is a field "Label Field" of group "Flavors" of card "UNIX" of tStack then
      put the long id of field "Label Field" of group "Flavors" of card "UNIX" of tStack into tModel
   end if
   if tModel is empty then exit oxtbStandaloneTargets
   if there is a field "Label Field" of tGroup then
      put the long id of field "Label Field" of tGroup into tLabel
   else if there is a field "oxtbBuildFor" of pTarget then
      put the long id of field "oxtbBuildFor" of pTarget into tLabel
   else
      put oxtbStandaloneField(tStack, "oxtbBuildFor", tModel) into tLabel
      set the rect of tLabel to the rect of tModel
   end if
   if the text of tLabel is empty then
      set the margins of tLabel to the margins of tModel
      set the textAlign of tLabel to the textAlign of tModel
      set the text of tLabel to the text of tModel
   end if
   -- whether it shows a target
   put false into tShown
   repeat with i = 1 to the number of buttons of tGroup
      if the visible of button i of tGroup then put true into tShown
   end repeat
   if there is a field "oxtbNoEngine" of pTarget then
      put the long id of field "oxtbNoEngine" of pTarget into tNote
   else if tShown then
      exit oxtbStandaloneTargets
   else
      put oxtbStandaloneField(tStack, "oxtbNoEngine", tModel) into tNote
      set the dontWrap of tNote to false
      set the textAlign of tNote to "left"
      set the margins of tNote to the margins of tModel
      put the rect of tModel into tRect
      put the right of tModel + 1 - the margins of tModel into item 1 of tRect
      put the width of tStack - 16 into item 3 of tRect
      put item 2 of tRect + 2 * (item 4 of tRect - item 2 of tRect) into item 4 of tRect
      set the rect of tNote to tRect
      set the text of tNote to "This download has no engine to build for" && tPlatform & ". Help > User Guide, under" \
            && quote & "Making an application" & quote & ", says how to add one."
   end if
   set the visible of tNote to not tShown
end oxtbStandaloneTargets

-- A field for words on the card of pStack that is open, as pModel is
-- drawn: locked, with no border, in its font
function oxtbStandaloneField pStack, pName, pModel
   local tDefault, tField
   put the defaultStack into tDefault
   lock messages
   set the defaultStack to the short name of pStack
   create field pName
   put the long id of it into tField
   set the defaultStack to tDefault
   set the lockText of tField to true
   set the traversalOn of tField to false
   set the showBorder of tField to false
   set the opaque of tField to false
   set the threeD of tField to false
   set the dontWrap of tField to true
   set the textFont of tField to the textFont of pModel
   set the textSize of tField to the textSize of pModel
   set the textStyle of tField to the textStyle of pModel
   unlock messages
   return tField
end oxtbStandaloneField

# OXTB7: labels cut off on Linux and Windows. The IDE's windows were laid
# out with macOS's fonts, and Linux's and Windows' are wider, so in the
# Standalone Settings, Find and Replace and the Message Box a few words
# lost letters ("Print Dialo", "Case Sensitiv", "egal Trademarks:", "Show
# the IDE's own Variable"). As each card of those windows opens (each pane
# of the Standalone Settings is a card, and each mode of the Message Box), a
# label button or a locked one-line field on it whose words need up to
# kOxtbFitMost more pixels than it has is made that much wider, on the side
# its words grow to: to the right, or to the left for a right-aligned one
# (a centred one is left as it is). Only when nothing is there: no control
# a user can see with it meets the strip it takes (a hidden one, or one in
# another pane of a card that shows one pane at a time, is not seen with
# it; nor is a neighbour whose edge only touches the strip's top or bottom
# by kOxtbFitEdge pixels), and the strip is inside the window. A label in
# a locked group is measured by the part of it the group shows, and the
# group is made as wide as the label's new place. A label that
# fits, as every one does with macOS's fonts, is left as it is. Only the
# card that is open is measured: a closed card's words have no font yet,
# and measure narrower than they draw. In memory only, as
# oxtbInspectorSections; the stacks are not changed.
constant kOxtbFitStacks = "revStandaloneSettings,revSearch,Message Box"
constant kOxtbFitMost = 40
constant kOxtbFitEdge = 3
constant kOxtbFitStyles = "standard,default,rectangle,roundrect,shadow,transparent,opaque,checkbox,radioButton"

-- (after the card's own preOpenCard and openCard, which set its labels'
-- words, and once it is open; nothing is queued for any other stack's
-- cards, so a user's stack sees no message it did not see before)
local sFitPending
command oxtbFitLabelsLater pTarget
   if word 1 of pTarget is not "card" then exit oxtbFitLabelsLater
   if the short name of the owner of pTarget is not among the items of kOxtbFitStacks then exit oxtbFitLabelsLater
   if sFitPending is empty then send "oxtbFitPendingLabels" to me in 0 milliseconds
   put pTarget & return after sFitPending
end oxtbFitLabelsLater

command oxtbFitPendingLabels
   local tTargets
   put sFitPending into tTargets
   put empty into sFitPending
   repeat for each line tTarget in tTargets
      try
         if there is a tTarget then oxtbStandaloneTargets tTarget
      end try
      try
         if there is a tTarget then oxtbFitLabels tTarget
      end try
   end repeat
end oxtbFitPendingLabels

-- pTarget: the card that opened
command oxtbFitLabels pTarget
   local tStack, tCard, tControl, tNeeds, tStrip
   if word 1 of pTarget is not "card" then exit oxtbFitLabels
   put the long id of pTarget into tCard
   put the long id of the owner of tCard into tStack
   if word 1 of tStack is not "stack" or the short name of tStack is not among the items of kOxtbFitStacks then exit oxtbFitLabels
   if the mode of tStack is 0 or the long id of this card of tStack is not tCard then exit oxtbFitLabels
   oxtbFitPushLabel tCard
   repeat with i = 1 to the number of controls of tCard
      put the long id of control i of tCard into tControl
      put oxtbFitNeeds(tControl) into tNeeds
      if tNeeds <= 0 or tNeeds > kOxtbFitMost then next repeat
      -- the strip the label takes, beside the part of it its groups show,
      -- on the side its words grow to
      put oxtbFitShown(tControl) into tStrip
      switch the textAlign of tControl
         case "right"
            put item 1 of tStrip into item 3 of tStrip
            subtract tNeeds from item 1 of tStrip
            if item 1 of tStrip < 0 then next repeat
            break
         case "center"
            next repeat
         default
            put item 3 of tStrip into item 1 of tStrip
            add tNeeds to item 3 of tStrip
            if item 3 of tStrip > the width of tStack then next repeat
      end switch
      if oxtbFitBlocked(tCard, tControl, tStrip) then next repeat
      set the rect of tControl to min(item 1 of tStrip, item 1 of the rect of tControl), item 2 of tStrip, \
            max(item 3 of tStrip, item 3 of the rect of tControl), item 4 of tStrip
      oxtbFitWidenGroups tControl, tStrip
   end repeat
   repeat with i = 1 to the number of controls of tCard
      oxtbFitUncover tCard, the long id of control i of tCard
   end repeat
end oxtbFitLabels

-- A check box with no words of its own, put beside a label's words, that
-- covers some of them in a wider font ("In App Purchasin[g]" on the
-- Android pane, whose box is beside its heading): moved to 4 pixels after
-- them, when nothing is there and it stays in the window
command oxtbFitUncover pCard, pBox
   local tField, tWords, tRect, tLeft, tStrip
   if word 1 of pBox is not "button" or the style of pBox is not "checkbox" then exit oxtbFitUncover
   if the showName of pBox and word 1 to -1 of the label of pBox is not empty then exit oxtbFitUncover
   if the showName of pBox and the label of pBox is empty then exit oxtbFitUncover
   if not oxtbFitSeen(pBox) then exit oxtbFitUncover
   put the rect of pBox into tRect
   repeat with i = 1 to the number of controls of pCard
      put the long id of control i of pCard into tField
      if word 1 of tField is not "field" or not the lockText of tField then next repeat
      if the long id of the owner of tField is not the long id of the owner of pBox then next repeat
      if word 1 to -1 of line 1 of the text of tField is empty or not oxtbFitSeen(tField) then next repeat
      put the formattedRect of word 1 to -1 of line 1 of tField into tWords
      -- (the box meets the words by more than 2 pixels each way)
      if min(item 3 of tWords, item 3 of tRect) - max(item 1 of tWords, item 1 of tRect) <= 2 \
            or min(item 4 of tWords, item 4 of tRect) - max(item 2 of tWords, item 2 of tRect) <= 2 then next repeat
      put item 3 of tWords + 4 into tLeft
      put tLeft, item 2 of tRect, tLeft + the width of pBox, item 4 of tRect into tStrip
      if item 3 of tStrip > the width of the owner of pCard then exit oxtbFitUncover
      if oxtbFitBlocked(pCard, pBox, tStrip, tField) then exit oxtbFitUncover
      set the rect of pBox to tStrip
      exit oxtbFitUncover
   end repeat
end oxtbFitUncover

-- The Android pane's box for the sender ID of its push notifications
-- (field "Push Sender ID", which the Android standalone builder reads)
-- was saved with no label beside it: a box no one could name. The first
-- time the pane opens, a label is made for it, a copy of the Status Bar
-- Icon's below it, beside it, as the pane's other labels are beside
-- theirs. In memory only, as the rest; no message of its making is sent,
-- so the IDE does not count the window as changed.
command oxtbFitPushLabel pCard
   local tField, tLike, tLabel
   if the short name of pCard is not "Android" then exit oxtbFitPushLabel
   if there is not a field "Push Sender ID" of pCard or there is not a field "Status Bar Icon Label" of pCard \
         or there is a field "Push Sender ID Label" of pCard then exit oxtbFitPushLabel
   put the long id of field "Push Sender ID" of pCard into tField
   put the long id of field "Status Bar Icon Label" of pCard into tLike
   if word 1 of the owner of tField is not "group" then exit oxtbFitPushLabel
   lock messages
   create field "Push Sender ID Label" in (the long id of the owner of tField)
   put it into tLabel
   set the properties of tLabel to the properties of tLike
   -- (on MacOS the properties set as one did not make it the label that
   -- tLike is: left-aligned, unlocked. What makes a label is set by name)
   set the textAlign of tLabel to the textAlign of tLike
   set the lockText of tLabel to the lockText of tLike
   set the dontWrap of tLabel to the dontWrap of tLike
   set the traversalOn of tLabel to the traversalOn of tLike
   set the opaque of tLabel to the opaque of tLike
   set the showBorder of tLabel to the showBorder of tLike
   set the name of tLabel to "Push Sender ID Label"
   set the rect of tLabel to item 1 of the rect of tLike, item 2 of the rect of tField - 1, \
         item 3 of the rect of tLike, item 2 of the rect of tField + the height of tLike - 1
   set the text of tLabel to "Push Sender ID"
   unlock messages
end oxtbFitPushLabel

-- the pixels pControl's words need beyond its width: a label button's or
-- a locked one-line field's (as tools/ci/ui-tour.livecodescript measures
-- them), or 0
function oxtbFitNeeds pControl
   local tNeeds
   switch word 1 of pControl
      case "button"
         if not the showName of pControl or the icon of pControl is not 0 then return 0
         if the style of pControl is not among the items of kOxtbFitStyles then return 0
         put the formattedWidth of pControl - oxtbFitMargin(pControl, 3) - oxtbFitShownWidth(pControl) into tNeeds
         break
      case "field"
         if not the lockText of pControl or not the dontWrap of pControl or the hScrollbar of pControl then return 0
         if the number of lines of the text of pControl is not 1 then return 0
         put the formattedWidth of pControl - oxtbFitMargin(pControl, 3) \
               - (oxtbFitShownWidth(pControl) - the borderWidth of pControl) into tNeeds
         break
      default
         return 0
   end switch
   if tNeeds > 0 then return tNeeds + 2
   return 0
end oxtbFitNeeds

-- the part of pControl's rect that the locked groups it is in show: a
-- locked group cuts off what is outside it ("Show the IDE's own Messag"
-- in the Message Box, whose check box is a little wider than its group)
function oxtbFitShown pControl
   local tRect, tOwner
   put the rect of pControl into tRect
   put the long id of the owner of pControl into tOwner
   repeat 100 times
      if word 1 of tOwner is not "group" then exit repeat
      if the lockLoc of tOwner then
         put max(item 1 of tRect, item 1 of the rect of tOwner) into item 1 of tRect
         put min(item 3 of tRect, item 3 of the rect of tOwner) into item 3 of tRect
      end if
      put the long id of the owner of tOwner into tOwner
   end repeat
   if item 3 of tRect < item 1 of tRect then put item 1 of tRect into item 3 of tRect
   return tRect
end oxtbFitShown

function oxtbFitShownWidth pControl
   local tRect
   put oxtbFitShown(pControl) into tRect
   return item 3 of tRect - item 1 of tRect
end oxtbFitShownWidth

-- each locked group pControl is in made as wide as pStrip, where it was
-- narrower, so it shows the label's words; its controls are kept where
-- they are (a group with one control sizes that control with it)
command oxtbFitWidenGroups pControl, pStrip
   local tOwner, tRect, tRects
   put the long id of the owner of pControl into tOwner
   repeat 100 times
      if word 1 of tOwner is not "group" then exit repeat
      if the lockLoc of tOwner then
         put the rect of tOwner into tRect
         if item 1 of pStrip < item 1 of tRect or item 3 of pStrip > item 3 of tRect then
            put empty into tRects
            repeat with i = 1 to the number of controls of tOwner
               put the rect of control i of tOwner & return after tRects
            end repeat
            set the rect of tOwner to min(item 1 of pStrip, item 1 of tRect), item 2 of tRect, \
                  max(item 3 of pStrip, item 3 of tRect), item 4 of tRect
            repeat with i = 1 to the number of controls of tOwner
               if the rect of control i of tOwner is not line i of tRects then
                  set the rect of control i of tOwner to line i of tRects
               end if
            end repeat
         end if
      end if
      put the long id of the owner of tOwner into tOwner
   end repeat
end oxtbFitWidenGroups

function oxtbFitMargin pObject, pSide
   local tMargins
   put the margins of pObject into tMargins
   if the number of items of tMargins < 4 then return item 1 of tMargins
   return item pSide of tMargins
end oxtbFitMargin

-- whether a control a user can see with pControl meets pStrip: any
-- control on the card but a group, a hidden one (oxtbFitSeen), one in
-- another pane than pControl's (oxtbFitApart), one that meets the strip
-- only in its top or bottom kOxtbFitEdge pixels, and pAlso (if given)
function oxtbFitBlocked pCard, pControl, pStrip, pAlso
   local tOther, tRect
   add kOxtbFitEdge to item 2 of pStrip
   subtract kOxtbFitEdge from item 4 of pStrip
   repeat with i = 1 to the number of controls of pCard
      put the long id of control i of pCard into tOther
      if tOther is pControl or tOther is pAlso or word 1 of tOther is "group" then next repeat
      put the rect of tOther into tRect
      if item 1 of pStrip >= item 3 of tRect or item 1 of tRect >= item 3 of pStrip \
            or item 2 of pStrip >= item 4 of tRect or item 2 of tRect >= item 4 of pStrip then next repeat
      if not oxtbFitSeen(tOther) then next repeat
      if oxtbFitApart(pControl, tOther) then next repeat
      return true
   end repeat
   return false
end oxtbFitBlocked

-- whether pControl and every group it is in are visible
function oxtbFitSeen pControl
   local tObject
   put pControl into tObject
   repeat 100 times
      if word 1 of tObject is among the items of "card,stack," then return true
      if not the visible of tObject then return false
      put the long id of the owner of tObject into tObject
   end repeat
   return true
end oxtbFitSeen

-- whether two controls are in different panes of one window, shown one at
-- a time: below the group or card they are both in, each is in a group of
-- its own, and those two groups take the same place (most of the smaller)
function oxtbFitApart pOne, pTwo
   local tOwners, tObject, tOne, tTwo, tA, tB, tWidth, tHeight
   -- each of pOne's owners, and the one below it on the way to pOne
   put pOne into tObject
   repeat 100 times
      if word 1 of tObject is among the items of "card,stack," then exit repeat
      put tObject into tOwners[the long id of the owner of tObject]
      put the long id of the owner of tObject into tObject
   end repeat
   -- the lowest owner of pTwo's that is one of pOne's
   put pTwo into tTwo
   put the long id of the owner of pTwo into tObject
   repeat 100 times
      if tOwners[tObject] is not empty then exit repeat
      if word 1 of tObject is among the items of "card,stack," then return false
      put tObject into tTwo
      put the long id of the owner of tObject into tObject
   end repeat
   put tOwners[tObject] into tOne
   if word 1 of tOne is not "group" or word 1 of tTwo is not "group" then return false
   put the rect of tOne into tA
   put the rect of tTwo into tB
   put min(item 3 of tA, item 3 of tB) - max(item 1 of tA, item 1 of tB) into tWidth
   put min(item 4 of tA, item 4 of tB) - max(item 2 of tA, item 2 of tB) into tHeight
   if tWidth <= 0 or tHeight <= 0 then return false
   return tWidth * tHeight * 2 > min((item 3 of tA - item 1 of tA) * (item 4 of tA - item 2 of tA), \
         (item 3 of tB - item 1 of tB) * (item 4 of tB - item 2 of tB))
end oxtbFitApart

# OK-2007-07-06 : Reworked recent paths system
command revUpdateRecentFiles pStack
   if there is no stack pStack then
      exit revUpdateRecentFiles
   end if
   
   if char 1 to 3 of pStack is "rev" or pStack is among the items of "Message Box,Home,answer dialog,ask dialog,script debugger,file selector,color chooser" then
      exit revUpdateRecentFiles
   end if
   
   if the effective filename of stack pStack is empty then
      exit revUpdateRecentFiles
   end if
   
   revIDEAddRecentPath the effective filename of stack pStack
end revUpdateRecentFiles

on rawKeyUp pWhich
   if pWhich is 65386 then send "menuPick" && quote & "Help Contents" & quote to btn "Help" of stack "revMenuBar"
   pass rawKeyUp
end rawKeyUp

# OK-2008-03-19 : No longer needed with new debugger
--local lMessageID

on openStack
   global gREVPalettes
   
   local tStackName
   if gREVPalettes is not empty then
      put revTargetStack() into tStackName
      
      if char 1 to 3 of tStackName is "rev" or char 1 to 3 of tStackName is "copy of rev" or tStackName is "Message box" and the mode of stack tStackName is 4 and the visible of stack tStackName is false then
         send "menuPick" && quote & "Palettes" & quote to btn "View" of stack "revMenuBar"
         if the bottom of stack tStackName > item 4 of the screenRect or the right of stack tStackName > item 3 of the screenRect then
            set the bottomRight of stack tStackName to item 3 to 4 of the windowBoundingRect
         end if
      end if
   end if
   
   # OK-2008-03-19 : Modifications for new debugger
   # Activate breakpoints for newly opened stack, but only if its a real "openStack" as opposed
   # to something doing "send openstack to button revfrontscript"
   
   #  if "revCheckBreakPoints" is in the pendingMessages then cancel lMessageID
   #  send "revCheckBreakPoints" to me in 500 milliseconds
   #  put the result into lMessageID
   
   # CW-2015-10-05: [[ Bug 16079 ] Move activating breakpoints to preOpenStack so they will be triggered earlier
   
   #  local tTarget
   #  put the long id of the target into tTarget
   #  if tTarget is not the long id of me then
   #     local tStack
   #     put revTargetStack(tTarget) into tStack
   #     if revDebuggerEnabled() then
   #        revDebuggerActivateBreakpoints the long id of stack tStack
   #     end if
   #  end if
   
   if not gREVSuppressMessages or (gREVSuppressMessages and revOKTarget()) then pass openStack
end openStack

on revCheckBreakPoints
   # OK-2008-03-19 : Modifications for new debugger, this is no longer needed.
   #  if the traceStack is empty then
   #    if the cREVScriptDebugMode of stack "revPreferences" then 
   #      set the cREVScriptDebugMode of stack "revPreferences" to true
   #    end if
   #  end if
end revCheckBreakPoints

local lNoRecurse

on preOpenCard
   global gREVStackName
   
   try
      oxtbFitLabelsLater the long id of the target
   end try
   
   if lNoRecurse then
      put false into lNoRecurse
      pass preOpencard
   end if
   
   local tReturn
   if the mode of stack "revAnimation" is not 0 then
      put the defaultStack into tReturn
      lock screen
      set the defaultStack to "revAnimation"
      put true into lNoRecurse
      send "preOpenCard" to cd 1 of stack "revAnimation"
      unlock screen
      set the defaultStack to tReturn
   end if
   
   local tTarget
   put revTargetStack() into tTarget
   if char 1 to 3 of tTarget is not "rev" and char 1 to 11 of tTarget is not "Copy of rev" and "cREVGeometryCache" is among the lines of the customPropertySets of the target \
          and (the cREVGeometryCache["order"] of this cd is empty \
          or the cREVGeometryCache["total"] of this cd is not the number of controls \
          or the number of words in the customKeys["cREVGeometryCacheIDs"] of this cd is 0) \
          then
      revCacheGeometry
   else if "cREVGeometryCache" is among the lines of the customPropertySets of stack revTargetStack() and the cREVGeometryCache["stackID"] of stack revTargetStack() is not the id of stack revTargetStack() then
      revCacheGeometry
      repeat with i = 1 to the number of cds
         set the cREVGeometryCache["order"] of cd i to empty
      end repeat
   end if
   if the cREVGeometry["preOpenCardUpdate"] of this cd of stack tTarget is true then revUpdateGeometry
   
   global gREVMessageDispatch
   repeat for each line l in gREVMessageDispatch["revPreOpenCard"]
      send "revPreOpenCard" to this cd of stack l
   end repeat
   
   
   
   
   if not gREVSuppressMessages or (gREVSuppressMessages and revOKTarget()) then pass preOpenCard
end preOpenCard

local lPrefsSaveTime

on closeStack
   global gREVTargetStack, gREVShowStacks, gREVShutDown
   
   put "stack" && quote & revTargetStack() & quote into gREVTargetStack
   
   send "revUpdateScriptEdit" to me in 10 milliseconds
   send "revCloseUpdate" to me in 100 milliSeconds
   
   local tStack
   put revTargetStack(the long id of the target) into tStack
   put the mainStack of stack tStack into tStack
   
   local tStacks
   put tStack into tStacks
   if the substacks of stack tStack is not empty
   then put cr & the substacks of stack tStack after tStacks
   send "revCheckStackOpen tStack,tStacks" to me in 1 second
   
   --update recent files
   local tTargetStack
   put revTargetStack(the long id of the target) into tTargetStack
   revUpdateRecentFiles tTargetStack
   
   # OK-2008-09-03 : Bug 7073 - This can cause property inspector dialogs to lock up for some reason,
   # this problem is avoided by moving this line to resumeStack in the start centre.
   --   send "updateRecentStacks" to stack "revStartCenter"
   
   # OK-2008-01-25 : Bug 5337. The recent files must be kept in a cleaned state in order to preserve
   # compatibility with 2.8.1 and older versions of LiveCode
   revIDECleanRecentPaths
   
   # OK-2008-08-11 : If the destroyStack property of the stack being closed is true, then the
   # stack will be removed from memory, and any script editors affected by this must be closed.
   if the destroyStack of stack tTargetStack then
      revIDEHandleObjectDeleted the long id of stack tTargetStack
   end if
   
   if gREVTargetSTack is empty or (there is not a stack gREVTargetStack) then exit closeStack
   
   if word 1 of gREVTargetStack is not "stack" then
      put "stack" && quote before gREVTargetStack
      put quote after gREVTargetStack
   end if
   
   if the seconds - lPrefsSaveTime > 20 then -- save more frequently to keep data on unexpected exit
      -- MM-2011-03-13: [[ Bug 10073]] Make sure the stack file version is maintained at 2.7 for backwards compatability reasons
      revInternal__SavePreferences
      
      put the seconds into lPrefsSaveTime
   end if
   
   if not gREVShutDown then
      if there is a gREVTargetStack and not (the destroyStack of gREVTargetStack) and the short name of gREVTargetStack is among the lines of revFilterstacksList(the short name of gREVtargetStack) then
         local tStackslist
         if the cASKDestroy of stack "revPreferences" is among the items of "ask,remove" then
            put the mainStack of gREVTargetStack & cr & the substacks of stack (the mainStack of gREVTargetStack) into tStackslist
            
            local tAllClosed
            put true into tAllClosed
            repeat for each line l in tStacksList
               if l is empty then next repeat
               if quote & l & quote is word 2 of gREVTargetStack then next repeat
               if the mode of stack l is 0 then
                  put true into tAllClosed
               else
                  put false into tAllClosed
                  exit repeat
               end if
            end repeat
            
            local tStackName
            put revTargetStack() into tStackName
            
            local tFileName
            # OK-2008-08-05 : Bug 6562 - Bug where the user was being prompted to delete the home stack on startup,
            # caused by revIDEStack returning true/false instead of empty/non-empty.
            --            if tAllClosed and revIDEStack(the effective filename of stack tStackName) is not empty then
            if tAllClosed and not revIDEStack(the effective filename of stack tStackName) then
               put the effective fileName of gREVTargetStack into tFileName
               
               # TH - 7689 improved wording of warning message
               if tFileName is empty and the cASKDestroy of stack "revPreferences" is "ask" then 
                  answer question "You have closed the last stack in this file.  Since it has not yet been saved if you proceed you will be unable to recover it.  Do you want to remove all stacks in this file from memory?  (You can turn this warning off in Preferences under the Edit menu.)" with "No" or "Yes"
               else if the cASKDestroy of stack "revPreferences" is "ask" then 
                  answer question "You have closed the last stack in file" && tFilename & ".  Do you want to remove all stacks in this file from memory?  (You can turn this warning off in Preferences under the Edit menu.)" with "No" or "Yes"
               end if
               --               if tFileName is empty then 
               --                  put "[stack not saved - no file found]" into tFileName
               --               end if
               --               if the cASKDestroy of stack "revPreferences" is "ask" then 
               --                  answer question "You have closed the last stack in file" && tFilename & ".  Do you want to remove all stacks in this file from memory?  (You can turn this warning off in Preferences under the Edit menu.)" with "No" or "Yes"
               --               end if
               
               
               
               
               if it is not "No" then
                  local tMainStack
                  # Bug 4192
                  put line 1 of tStacksList into tMainstack
                  send "revDeleteStack tMainStack" to me in 150 milliseconds
                  exit closeStack
               end if
            end if
         end if
      end if
   end if
   
   revSetActiveStacks
   
   --  if the mode of stack "revSearch" is not 0 then
   --    send "revCloseStack" to stack "revSearch"
   --  end if
   
   global gREVMessageDispatch
   repeat for each line l in gREVMessageDispatch["revCloseStack"]
      send "revCloseStack" to this cd of stack l
   end repeat
   
   --set the executionError to empty
   
   # LG-2008-04-22
   revIDEStartCenterCheckOnStackClose tStack
   --------------------------------------------------
   
   
   if not gREVSuppressMessages or (gREVSuppressMessages and revOKTarget()) then pass closeStack
end closeStack


on revDeleteStack pWhichStacks
   repeat for each line l in pWhichStacks
      delete stack l
   end repeat
end revDeleteStack

on revCheckStackOpen pStack, pStacks
   if the mode of stack "revApplicationOverview" is not 0 and there is not a stack pStack 
   then send "revAODeleteStack pStack, pStacks" to stack "revApplicationOverview"
end revCheckStackOpen

# TH-2008-06-18 : Bug 6217, This is now handled in revbackscript which prevents the accidental 
# closing of unsaved new stacks when messages are suppressed
on closeStackRequest
   local tResult
   revIDEHandleCloseStackRequest the long id of the target
   put the result into tResult
   if tResult is "pass" then
      pass closeStackRequest
   end if
   
   if tResult is "exit to top" then
      exit to top
   end if
end closeStackRequest


on revCloseUpdate
   global gREVStacksList, gREVMessageDispatch
   if "revCloseUpdate" is in the pendingMessages then exit revCloseUpdate
   revCheckToolbar
   put empty into gREVStacksList
   put empty into gREVMessageDispatch
   
   local tOpenList
   put the openStacks into tOpenList
   repeat for each line l in tOpenList
      if char 1 to 3 of l is "rev" then
         if the cREVGetsUpdate of stack l is true then 
            put l & cr after gREVStacksList
         end if
      end if
      
      local tLoadArray
      if there is a stack l then
         put the customProperties["cREVLoadInfo"] of stack l into tLoadArray
      end if
      repeat for each line x in keys(tLoadArray)
         if tLoadArray[x] is true and l is not among the lines of gREVMessageDispatch[x] then put l into line (the number of lines in gREVMessageDispatch[x]+1) of gREVMessageDispatch[x]
      end repeat
   end repeat
   delete last char of gREVStacksList
end revCloseUpdate

-- **Bookmark Entry** Editing Handlers

on revCheckToolbar
if the topStack is empty then exit revCheckToolBar
  if the mode of the topStack is not 1 and the cREVNewObject of stack "revmenubar" is "Card"  then send "revUpdatePalette" to cd 1 of stack "revMenuBar"
  else if the mode of the topStack is 1 and the cREVNewObject of stack "revmenubar" is "Stack" then send "revUpdatePalette" to cd 1 of stack "revMenubar"
end revCheckToolbar

on mouseDown pWhich
  local tResult
  revIDEHandleMouseDown pWhich, the long id of the target
  put the result into tResult
  
  switch tResult
  case "exit"
    exit mouseDown
    break
  case "exit to top"
    exit to top
    break
  default
    if not gREVSuppressMessages or (gREVSuppressMessages and revOKTarget()) then 
      pass mouseDown
    end if
  end switch
end mouseDown

on revClearBlock
  # OK-2008-03-31 : No longer needed, but kept here just in case other stuff refers to it.
  
  --put false into lBlockMouseUp -- don't continue to block mouseUps after editing a script
  -- might be needed if the user edits script with shortcut and moves mouse outside, mouseRelease instead of mouseUp
end revClearBLock

on revSetEdited pWhich
  if the mode of stack "revSaving" is 0 then put "edited" into gREVStackStatus[pWhich]
end revSetEdited

on mouseUp pWhich
  local tTarget
  put the long id of the target into tTarget
  
  local tResult
  revIDEHandleMouseUp pWhich, tTarget
  put the result into tResult
  
  switch tResult
  case "pass"
    pass mouseUp
    break
  case "exit"
    exit mouseUp
    break
  case "exit to top"
    exit to top
  default
    if not gREVSuppressMessages or (gREVSuppressMessages and revOKTarget()) then
      pass mouseUp
    end if
  end switch
end mouseUp

# Middle mouse button releases are swallowed when the click toggled the tool in
# revIDEHandleMouseDown: they must not reach controls (e.g. the tools palette
# "mac switcher" button). Every other mouseRelease goes on as in LiveCode,
# where the front script had no mouseRelease handler.
on mouseRelease pWhich
  if pWhich is 2 and revIDEMiddleClickTaken() then exit to top
  pass mouseRelease
end mouseRelease

on mouseDoubleUp pButtonNo, pTarget
  if pButtonNo is 2 and revIDEMiddleClickTaken() then exit to top
  if revCheckEdit(pTarget) then send "revBuildPropertyPalette" to stack "revTemplatePalette"
  else if not gREVSuppressMessages or (gREVSuppressMessages and revOKTarget()) then pass mouseDoubleUp
end mouseDoubleUp

on openField
   local tTargetStack
  put revTargetStack() into tTargetSTack
  if the mode of stack tTargetStack is 1 and the mode of stack "revSaving" is 0 then put "edited" into gREVStackStatus[tTargetSTack]
  if not gREVSuppressMessages or (gREVSuppressMessages and revOKTarget()) then pass openField
end openField

on closeField
  if the cREVGetsUpdate of stack revTargetStack() is not empty then set the backPattern of the target to empty
  if not gREVSuppressMessages or (gREVSuppressMessages and revOKTarget()) then pass closeField
end closeField

on scrollBarDrag
   if the cREVGeneral["inLineImages"&the number of this cd] of the target is true then
      local tGroupName
      put the short name of the target & "images"&the number of this cd into tGroupName
      set the scroll of group tGroupName to the scroll of the target
   end if
   if not gREVSuppressMessages or (gREVSuppressMessages and revOKTarget()) then pass scrollBarDrag
end scrollBarDrag

on menuPick
  if the cREVGetsUpdate of stack revTargetStack() is true then set the backPattern of the target to empty
  if not gREVSuppressMessages or (gREVSuppressMessages and revOKTarget()) then pass menuPick
end menuPick

# OK-2007-07-03: Bug 4768. If Messages are supressed we need to block the dragMove message here to fix the bug.
on dragMove
  if not gREVSuppressMessages then
    pass dragMove
  end if
end dragMove


function revCheckDelete
   if the selectedField is not empty then return true
   
   local tSelObj
   put the selobj into tSelObj
   filter tSelobj with "group*"
   repeat for each line l in tSelObj
      if word 1 of l is "group" and the number of lines in the cardNames of l > 1 then
         answer warning "This group is placed on multiple cards," & cr & "really delete it?" with "Yes" or "No"
         if it is "No" then return false
      end if
      
      if word 1 of l is "group" and the uProps["control type"] of l is "Data Grid" then
         answer warning "Would you like to delete the record template associated with this data grid? This action cannot be undone." with "Yes" or "No"
         if it is "Yes" then 
            put the uProps["record template"] of l into tTemplate
            put wordoffset("card",tTemplate) into tCardWord
            put word tCardWord to -1 of tTemplate into tTemplateCard
            put wordoffset("stack",tTemplate) into tStackWord
            put word tStackWord to -1 of tTemplate into tTemplateStack
            if the number of cards in stack tTemplateStack is 2 then delete stack tTemplateStack
            else 
               delete tTemplateCard
            end if
         end if
      end if
      
   end repeat
   
   local tMenuManagerBG
   if the mode of stack "revMenuManager" is not 0 and there is a bg id (the cREVMenuID of stack "revMenuManager") \
          of stack (the cREVDefaultStack of stack "revMenuManager") then
      put the long id of bg id (the cREVMenuID of stack "revMenuManager") \
             of stack (the cREVDefaultStack of stack "revMenuManager") into tMenuManagerBG
      repeat for each line l in tSelObj
         if l is tMenuManagerBG then
            answer warning "This group is being edited with the Menu Manager.  Really delete it?" with "Yes" or "No"
            if it is "No" then return false
         end if
      end repeat
   end if
   repeat for each line l in tSelobj
      if revIsMenuBarGroup(l) then
         answer warning "This group is the menubar on MacOS.  Really delete it?" with "Yes" or "No"
         if it is "No" then return false
      end if
   end repeat
   return true
end revCheckDelete

on backspaceKey
   lock screen
   if revCheckDelete() then 
      if not gREVSuppressMessages or (gREVSuppressMessages and revOKTarget()) then 
         --PM-2015-10-30: [[ Bug 16304 ]] Balance lock screen
         unlock screen
         pass backspaceKey
      end if
   else 
      pass backSpaceKey to metaCard
   end if
   unlock screen
end backspaceKey

on deleteKey
   lock screen
   if revCheckDelete() then 
      if not gREVSuppressMessages or (gREVSuppressMessages and revOKTarget()) then 
         unlock screen
         pass deleteKey
      end if
   else 
      pass deleteKey to metaCard
   end if
   unlock screen
end deleteKey

local lSeenErrors, lEmptyFile

on revVerboseDebug pWhat
   global gREVVerboseDebug
   set the cVerboseDebug of stack "revPreferences" to pWhat
   
   -- setting this 'cause its going to crash, so save now
   -- MM-2011-03-13: [[ Bug 10073]] Make sure the stack file version is maintained at 2.7 for backwards compatability reasons
  revInternal__SavePreferences
   
   set the cVerboseDebug of stack "revPreferences" to pWhat
   set the messageMessages to pWhat
   put pWhat into gREVVerboseDebug
   if pWhat then
      delete file "verboseLog.txt"
      open file "verboseLog.txt" for text write
   end if
end revVerboseDebug

on messageHandled t, m
  global gREVVerboseDebug
  if lEmptyFile > 50000 then -- about 10MB
    close file "verboseLog.txt"
    delete file "verboseLog.txt"
    open file "verboseLog.txt" for text write
    put 1 into lEmptyFile
  end if 
  if gREVVerboseDebug then 
    write "messageHandled" && the long time && t, m, the long id of the target & cr to file "verboseLog.txt"
    add 1 to lEmptyFile
  end if
  send "recordMessage t, m, the long id of the target, true" to card 1 of stack "revMessageWatcher"
end messageHandled

on messageNotHandled t, m
  global gREVVerboseDebug
  if gREVVerboseDebug then 
    write "messageNotHandled" && the long time && t, m, the long id of the target & cr to file "verboseLog.txt"
    add 1 to lEmptyFile
  end if
  send "recordMessage t, m, the long id of the target, false" to card 1 of stack "revMessageWatcher"
end messageNotHandled

on scriptParsingError pWhich
   global gREVSuppressErrors
   if gREVSuppressErrors then exit scriptParsingError
   
   local tDigest
   put MD5Digest(pWhich) into tDigest
   if tDigest is among the lines of lSeenErrors then exit scriptParsingError
   else put tDigest into line (the number of lines in lSeenErrors)+1 of lSeenErrors
   set the executionError of stack "revErrorDisplay" to empty
   set the scriptError of stack "revErrorDisplay" to pWhich
   set the errorObject of stack "revErrorDisplay" to the long id of the target
   if the mode of stack "revErrorDisplay" is not 0 then
      send "preOpenCard" to cd 1 of stack "revErrorDisplay"
      send "opencard" to cd 1 of stack "revErrorDisplay"
   else
      modeless "revErrorDisplay"
   end if
end scriptParsingError

# OK-2008-03-27 : Bug where right-click context menus don't work with messages suppressed
# Added ability to specify the target explicitly.

# Parameters
#   pTarget : the target of the event that invoked the popup menu
# Description
#   Shows the IDE's right-click context menu depending on the target type.
on revShowpopupmenu pTarget
   local tTarget
   if pTarget is not empty then
      put the long id of pTarget into tTarget
   else
      put the long id of the target into tTarget
   end if
   
   global gREVMenuTarget
   
   local tTargetStack
   put revTargetStack(tTarget) into tTargetStack
   
   local tHCAddressing
   put the hcAddressing of stack tTargetStack into tHCAddressing
   set the hcAddressing of stack tTargetStack to false
   
   put the long id of tTarget into gREVMenuTarget
   if the number of lines in (the selObj) > 1 and the long id of tTarget is among the lines of (the selObj) then
      send "revRefresh" to btn "MultiSelection" of this cd of stack "revMenuBar"
      popup button "MultiSelection" of this cd of stack "revMenubar"
      set the hcAddressing of stack tTargetStack to tHCAddressing
      exit revShowpopupmenu
   end if  
   switch word 1 of the name of tTarget
      case "button"
         if the menuName of tTarget is not empty then
            send "revRefresh" to btn "menu" of this cd of stack "revMenuBar"
            popup button "menu" of this cd of stack "revMenubar"
         else
            send "revRefresh" to btn "standard" of this cd of stack "revMenuBar"
            popup button "standard" of this cd of stack "revMenubar"
         end if
      break
      case "field"
         send "revRefresh" to btn "field" of this cd of stack "revMenuBar"
         popup button "field" of this cd of stack "revMenubar"
      break
      case "group"
         send "revRefresh" to btn "group" of this cd of stack "revMenuBar"
         popup button "group" of this cd of stack "revMenubar"
      break
      case "image"
         send "revRefresh" to btn "image" of this cd of stack "revMenuBar"
         popup button "image" of this cd of stack "revMenubar"
      break
      case "card"
         send "revRefresh" to btn "card" of this cd of stack "revMenuBar"
         popup button "card" of this cd of stack "revMenubar"
      break
      case "player"
         send "revRefresh" to btn "player" of this cd of stack "revMenuBar"
         popup button "player" of this cd of stack "revMenubar"
      break
      case "graphic"
         if the style of tTarget is "polygon" then
            send "revRefresh" to btn "polygon" of this cd of stack "revMenuBar"
            popup button "polygon" of this cd of stack "revMenubar"
         else
            send "revRefresh" to btn "standard" of this cd of stack "revMenuBar"
            popup button "standard" of this cd of stack "revMenubar"
         end if
      break
      default
         send "revRefresh" to btn "standard" of this cd of stack "revMenuBar"
         popup button "standard" of this cd of stack "revMenubar"
      break
   end switch
   set the hcAddressing of stack tTargetStack to tHCAddressing
end revShowpopupmenu

function revOKTarget pWhich
   local tParse
   if pWhich is not empty then put pWhich into tParse
   else put the long id of the target into tParse
   get wordOffset("stack",tParse)
   
   local tStackName, tStack
   put word (it) to (it+1) of tParse into tStackName
   put tStackName into tStack
   put the short name of tStackName into tStackName
   if char 1 to 3 of tStackName is "rev" then return true
   if tStackName is among the items of "Script Error,Execution Error,Script Errors,Home,Message Box,Script Debugger,Answer Dialog,Ask Dialog,file selector,Updater Wrapper" then return true
   -- OXTB7: the IDE's own stacks whose names begin with "oxt", not "rev"
   -- (libraries/oxtbtoolbar and oxtbhelp, updates/oxtUpdater). The Tools
   -- palette's quarter-second timer in oxtbtoolbar filled the Message
   -- Watcher, which hides only the IDE's messages, with oxtbTmTick,
   -- oxtbModern and oxtbLook. Only a file in the Toolset folder is the
   -- IDE's: a user's stack of such a name is still the user's.
   if char 1 to 3 of tStackName is "oxt" and revOKTargetInToolset(tStack) then return true
   
   return false
end revOKTarget

-- OXTB7: whether pStack is a file in the IDE's Toolset folder, the
-- folder this library's own folder (libraries) is in
private function revOKTargetInToolset pStack
   local tToolset, tFile
   try
      put the effective filename of me into tToolset
      set the itemDelimiter to "/"
      delete item -2 to -1 of tToolset
      put the effective filename of pStack into tFile
   catch tError
      return false
   end try
   if tToolset is empty or tFile is empty then return false
   return char 1 to (the number of chars of tToolset + 1) of tFile is (tToolset & "/")
end revOKTargetInToolset

--on colorChanged
--  put revPalettesList() into tList
--  repeat for each line l in tList
--    if the name of this cd of stack l is "revColors" then
--
--    end if
--  end repeat
--end colorChanged

function revGetProperties pObject
   --return list of properties for an object, excluding all custom properties
   --also works for global and local properties
   --includes synonyms
   set the customPropertySet of stack "revLibrary" to "cREVPropertiesList"
   
   local tProperties
   put the pObject of stack "revLibrary" into tProperties
   set the wholeMatches to true
   repeat for each item i in "customKeys,customProperties,customPropertySet,customPropertySets"
      delete line lineOffset(i,tProperties) of tProperties
   end repeat
   return tProperties
end revGetProperties

on revUpdateScriptEdit
  global gREVScriptEdit
  put true into gREVScriptEdit
end revUpdateScriptEdit

on moveStack pLeft, pTop
  if the platform is "MacOS" then -- prevent stack getting stuck under menu bar
    if pTop < the bottom of stack "revMenuBar" and the right of stack revTargetStack() < the right of stack "revMenuBar" + 5 then
      set the top of stack revTargetStack() to the bottom of stack "revMenuBar" + 20
    end if
  end if
  
  -- LG-2008-02-18
  -- Added to update a stacks position in it's property inspector when its moved.
  local tPropertyInspectors
  -- Returns a list of open property inspectors.
  put revPropertyPalettes(the long id of the owner of the target) into tPropertyInspectors
  repeat for each line tPropertyInspector in tPropertyInspectors
     -- LG-2008-02-18
    -- Bug 5993
    if the short name of this card of stack tPropertyInspector is "revStackSize&Position" then
      send "revUpdatePalette" to this card of stack tPropertyInspector
    end if
  end repeat
  
  pass moveStack
end moveStack

# OK-2008-03-27 : Bug 6229. Added ability to specify a target
on revCheckStackCollision pStack
  local tTarget
  if pStack is empty then
    put the long id of the target into tTarget
  else
    put pStack into tTarget
  end if
  
  local tOffset
  put wordOffset("stack",tTarget) into tOffset
  
  local tLongStack
  put word tOffset to -1 of tTarget into tLongStack
  
  local tStacks
  put the short name of tLongStack into tStacks
  if the mainStack of tLongStack is not tStacks
  then exit revCheckStackCollision
  
  local tFilePath
  put the fileName of tLongStack into tFilePath
  if the substacks of tLongStack is not empty 
  then put cr & the substacks of tLongStack after tStacks
  
  local tMainStacks
  put the mainStacks into tMainStacks
  
  local tFileInfo
  put empty into tFileInfo
  
  local tFilePath2, tStacks2
  repeat for each line l in tMainStacks
    put the fileName of stack l into tFilePath2
    if tFilePath2 is tFilePath then next repeat
    put l into tStacks2
    if the substacks of stack l is not empty
    then put cr & the substacks of stack l after tStacks2
    repeat for each line m in tStacks2
      if m is among the lines of tStacks then
        if tFilePath2 is not empty then put "in file" && tFilePath2 & space into tFileInfo
        answer warning "A stack" && quote & m & quote && tFileInfo & \
            "is already in memory.  The OXTB7 IDE does not distinguish stacks which have identical names, so editing these stack files while both are in memory could result in data loss."
            exit repeat
         end if
      end repeat
   end repeat
end revCheckStackCollision

private command log pMessage
  put pMessage & return after msg
end log

