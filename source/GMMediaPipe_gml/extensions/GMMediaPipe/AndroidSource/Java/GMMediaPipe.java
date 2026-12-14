package ${YYAndroidPackageName};

import com.gamemaker.mediapipe.GMMediaPipeEngine;

// The mediapipe_* functions are C++ (GMMediaPipeInternal calls them). This class only hands the C++ side the app's
// context, for the included files and for MediaPipe.
public final class GMMediaPipe extends GMMediaPipeInternal {
    public GMMediaPipe() {
        GMMediaPipeEngine.attach(RunnerActivity.CurrentActivity);
    }
}
