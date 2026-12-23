state("ProjectFLEA") {}

state("EscapeAcademy2Back2School"){}

startup 
{
    Assembly.Load(File.ReadAllBytes("Components/uhara10")).CreateInstance("Main");

    // i don't actually think this works LOL
    if (timer.CurrentTimingMethod == TimingMethod.RealTime)
    {
        var answer = MessageBox.Show(
            "LiveSplit is currently comparing against real time. " +
            "However, this auto-splitter requires comparing against game time.\n\n" +
            "Do you want to switch now?",
            "EscapeAcademy2Back2School Auto-Splitter",
            MessageBoxButtons.YesNo);

        if (answer == DialogResult.Yes)
            timer.CurrentTimingMethod = TimingMethod.GameTime;
    }

    settings.Add("enter", true, "Split on entering puzzle");

    settings.Add("TIC_Room_enter", false, "No Ticket", "enter");
    settings.Add("HEY_Room_enter", false, "A Clued Awakening", "enter");
    settings.Add("TOW_Room_enter", true, "That Rings a Bell", "enter");
    settings.Add("RAT_Room_enter", true, "Lightbulb Moment", "enter");
    settings.Add("HST_enter", true, "Think Inside the Box", "enter");
    settings.Add("HMI_Room_enter", true, "Eyes on the Prize", "enter");
    settings.Add("DET_Room_enter", false, "Pay Close Detention", "enter");
    settings.Add("GUN_Room_enter", true, "Death of an Artist", "enter");
    settings.Add("CY1_Room_enter", true, "The First Chamber", "enter");
    settings.Add("AHY_Room_enter", true, "Von Boyage", "enter");
    settings.Add("CY2_Room_enter", true, "The Second Chamber", "enter");
    settings.Add("CY3_Room_enter", true, "The Third Chamber", "enter");
    settings.Add("TRK_Room_enter", true, "Off the Rails", "enter");
    settings.Add("LAR_Room_enter", true, "Eye of the Brainstorm", "enter");
    settings.Add("PAL_Room_enter", false, "Mind Your Elders", "enter");

    settings.Add("complete", true, "Split on exiting puzzle");

    settings.Add("TIC_Room_exit", true, "No Ticket", "complete");
    settings.Add("HEY_Room_exit", true, "A Clued Awakening", "complete");
    settings.Add("TOW_Room_exit", true, "That Rings a Bell", "complete");
    settings.Add("RAT_Room_exit", true, "Lightbulb Moment", "complete");
    settings.Add("HST_exit", true, "Think Inside the Box", "complete");
    settings.Add("HMI_Room_exit", true, "Eyes on the Prize", "complete");
    settings.Add("DET_Room_exit", true, "Pay Close Detention", "complete");
    settings.Add("GUN_Room_exit", true, "Death of an Artist", "complete");
    settings.Add("CY1_Room_exit", true, "The First Chamber", "complete");
    settings.Add("AHY_Room_exit", true, "Von Boyage", "complete");
    settings.Add("CY2_Room_exit", true, "The Second Chamber", "complete");
    settings.Add("CY3_Room_exit", true, "The Third Chamber", "complete");
    settings.Add("TRK_Room_exit", true, "Off the Rails", "complete");
    settings.Add("LAR_Room_exit", true, "Eye of the Brainstorm", "complete");
    settings.Add("PAL_Room_exit", true, "Mind Your Elders", "complete");
}

init 
{
    vars.Utils = vars.Uhara.CreateTool("Unity", "Utils");
    vars.Instance = vars.Uhara.CreateTool("Unity", "IL2CPP", "Instance");

    vars.Instance.Watch<int>("currentState", "SceneManagerService", "currentState");
    vars.Instance.Watch<int>("fadeOut", "LoadingScreen", "fadeOutRoutine");
    vars.Instance.Watch<int>("cutsceneCount", "Cutscene", "activeCutsceneCount");

    vars.Instance.Watch<bool>("isNetworkLoading", "SceneManagerService", "instance", "isNetworkLoading", "m_InternalValue");

    var ptr_dialogueNode = vars.Instance.Get("VisualNovelSystem", "currentCutscene", "0x14");
    vars.Resolver.WatchString("novel", ptr_dialogueNode.Base, ptr_dialogueNode.Offsets);

    current.activeScene = vars.Utils.GetActiveSceneName();

    vars.loadBegun = false;
    vars.startQueued = false;
    vars.fadeOutCount = 0;
}

update
{
    vars.Uhara.Update();

    current.activeScene = vars.Utils.GetActiveSceneName() ?? current.activeScene;

    if (current.novel != old.novel)
    {
        print("novel: " + current.novel);
    }

    if (current.activeScene != old.activeScene)
        print(old.activeScene + " -> " + current.activeScene);

    // avoids the ugly 0.01s on timer when starting in a load
    if (old.activeScene != current.activeScene && (old.activeScene == "LocalSoloLobby" || old.activeScene == "OnlineLobby") && !vars.startQueued)
        vars.startQueued = true;

    // currentState 0 is completed so wait until it changes or is networkLoading, and only begin if not already begun
    if ((current.currentState != 0 || current.isNetworkLoading == true) && vars.loadBegun == false)
    {
        vars.loadBegun = true;
        print("load begun");
    }

    // bandaid fix for this transition
    if (vars.loadBegun && current.currentState == 0 && vars.fadeOutCount == 0)
        vars.fadeOutCount += 1;

    // the way that I decided to count "loading time" is as follows:
    // first, check the watched loading variables to see if any of them suggest a load has begun
    // then, wait for the loading screen to begin its fading out routing before unpausing the timer.
    // this is because I found that the loading variables would suggest loading is done far before the loading screen finishes,
    // and that the time between "loading finish" and fade out was wildly inconsistent, sometimes taking upwards of 10s.
    // I technically have no evidence that this is hardware dependent other than observations, but in the spirit of LRT i think it should be removed.
    //
    // the loading end check for 2 fade out assignments to occur.
    // the cue for a fade out being assigned is the fadeOut variable being non-zero.
    // if it is non zero and it is the second fade out, it will end the load and set the fade out count back to 0.
    // one bandaid patch left in this version is the re-assignment of the loading variables.
    // in certain parts of the game, the loading screen I am watching inexplicably stops updating, despite loading screens continuing in game
    // I have crawled through a decompilation to try and figure out why this is, but I haven't found anything remotely conclusive.
    // it seems to happen on transitions to a new chapter or time-skips, so if u are so inclined to look that is where I would suggest

    if (vars.loadBegun == true && current.fadeOut != 0 && current.fadeOut != old.fadeOut)
    {
        vars.fadeOutCount += 1;
        // include chapter transitions because they suck
        if (vars.fadeOutCount == 2)
        {
            vars.loadBegun = false;
            vars.fadeOutCount = 0;

            // eww
            vars.Instance.Watch<int>("currentState", "SceneManagerService", "currentState");
            vars.Instance.Watch<bool>("isNetworkLoading", "SceneManagerService", "instance", "isNetworkLoading", "m_InternalValue");
            vars.Instance.Watch<int>("fadeOut", "LoadingScreen", "fadeOutRoutine");
        }  
    }
}

start
{
    // only start timer after loading has finished
    // starting timer before load begins will leave an ugly 0.01-0.03 on the timer during loads.
    return vars.startQueued && !vars.loadBegun;
}

isLoading
{
    // technically another bandaid, for some reason if u just check for loadBegun it will pause later than it should.
    // literally no idea why it does that
    return current.currentState == 2 || vars.loadBegun;
}

onReset
{
    // begin runs on 1 fade out for the first loading screen
    vars.startQueued = false;
}

split
{
    if (settings["complete"])
    {
        if (old.activeScene != current.activeScene && (old.activeScene.Contains("_Room") || old.activeScene == "HST"))
        {
            if (settings[old.activeScene+"_exit"] == true)
                return true;
            else
                return false;
        }
    }
    
    if (settings["enter"])
    {
        if (old.activeScene != current.activeScene && (current.activeScene.Contains("_Room") || current.activeScene == "HST"))
        {
            if (settings[current.activeScene+"_enter"] == true)
	            return true;
            else
                return false;
        }
    }

    return current.novel == "Ch8_Gen3";
}