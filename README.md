<div align="center">
  <img src="assets/imgs/app_icon.png" width="120" alt="Recall logo">
  
  <h1>Recall</h1>

  <p>Your personal knowledge space.</p>
</div>

### What is it

Recall is personal knowledge tracking Android app built with Flutter. It helps you to track claims, facts, tips, and personal notes and recall them on the fly. And it also lets you backup your stored information to Google Drive so you don't accidentally lose it.

### How it looks

**Dark mode:**

<p align="center">
  <img width="24%" alt="Home screen - Dark" src="https://github.com/user-attachments/assets/1a657095-0dc1-4b6f-a9bd-94fff06e3e03" />
  <img width="24%" alt="Library screen - Dark" src="https://github.com/user-attachments/assets/1d95b44d-c584-48af-8611-9f3683aa4592" />
  <img width="24%" alt="Statistics screen - Dark" src="https://github.com/user-attachments/assets/ac4e956f-b755-417c-9157-cece1d5b956e" />
  <img width="24%" alt="Backup screen - Dark" src="https://github.com/user-attachments/assets/741800d6-6f33-43bb-b73c-e4db7b9f917a" />
</p>

**Light mode:**

<p align="center">
  <img width="24%" alt="Home screen - Light" src="https://github.com/user-attachments/assets/7aebc09d-4160-4ac7-a681-78aa82a9cb99" />
  <img width="24%" alt="Library screen - Light" src="https://github.com/user-attachments/assets/45575fd2-e1ba-4a4c-9d6c-24c5071935fa" />
  <img width="24%" alt="Statistics screen - Light" src="https://github.com/user-attachments/assets/d3bba9c2-8121-4166-8ec2-e8002eb4d55c" />
  <img width="24%" alt="Backup screen - Light" <img width="1080" height="2170" alt="IMG_20261206_164006" src="https://github.com/user-attachments/assets/6d151d04-1aa3-4d5a-b43c-cbd424637d3e" />
</p>

### Why its not "yet another notes app"

**I say so.**

**Another reason (professional)** : Unlike normal note-taking apps, Recall provides insights into your stored information and helps you track your progress in reviewing and verifying claims.

### Whats so cool about it (features)

- Minimalist monochromatic UI with light and dark theme modes.

- The app features 4 main types of information that can be stored and tracked:

  - `Facts`
  - `Claims`
  - `Tips` 
  - `Notes`

- The claims also have predefined statuses for better tracking:

  - `Unreviewed` : The claim hasn't been reviewed yet.
  - `Verified` : The claim has been reviewed and found to be correct.
  - `Disputed` : The claim is subject to conflicting evidence or interpretations.
  - `Incorrect` : The claim has been reviewed and turned out to be false.

- The stored information can be searched by title and user can provide a combination of filters along with their search query for finding the specific information they require.

- The `Statistics` screen displays the distribution of the information stored via interactive pie charts. It also shows the review progress for the claims.

- Users can backup their data on Google Drive by signing-in to their google account. Similarly, a backup can be restored via a single tap (well actually, it is two taps, and third tap depending on strategy you choose) :
  - `Merge` : Combines backup data with existing information. Matching records are updated when the backup contains a newer version. **This is recommended for most situations.**
  - `Replace` : Replaces the existing information with the contents of the backup. This basically removes existing data and **not recommended** in usual cases.

### The use case (and motivation)

We all doomscroll quite a lot. While doomscrolling, we usually come across multiple informative videos/shorts/reels where they tell us about some cool tips & tricks, or something cool about history but we all know, that social media isn't really a reliable source of info, so we always need to review/verify them, but since we are doomscrolling now, we just tell ourselves "I'll research about it later" (no we won't).

The problem is that we are going to forget it after 2-3 scrolls (2-3 year dagestan can fix it perhaps). That's exactly where this app helps.

You can quickly add a note, or tip by going to recall app. This is only going to take like 1 min at max. If the user makes a claim, like something about history and you don't want to end your doomscrolling session yet, you can add the claim with its status unreviewed.

Whenever you have time, you may open the app and filter only the unreviewed claims. Then you can go and actually verify them independently and update status accordingly.

Similarly when you learn about a new thing but not quite sure of specific details and want to brag about it with your friends, you can just add those stuff in the recall app. Then when with your friends, you can search for that and it'll come up instantly. Then you can professionally brag about it and optionally quote sources to assert your intellectual superiority.

That's also why the app's name is "**Recall**". 

## AI Disclosure

Just like any sane person nowadays, I used ChatGPT's assistance throughout the development of this app. Not to confuse it with **vibe coding**. 

### The vibe-coded parts:

The only part which you could call *'vibe-coded'*  is the `core/theme/app_theme.dart`.

The main idea of a monochromatic theme for both dark and light modes was still mine. I asked ChatGPT to generate one, and did very little modifications of my own.

Idk if it counts but the app icon is AI generated.

### How AI was used in development:

- Helping me identify possible errors in my implementations, and debug any bugs.

- Helping me with designing UI. It'd give me illustrations and I'd take it as a starting point and polish UI further.

- Helping me with using the 3rd party packages (`sqflite`, `google_sign_in`, `Google Drive API` etc.)

- Helping me with folder structure. (Well I already knew about this structure but its my second time using it, and first time using it for a project built from scratch).

- Giving me suggestions for the app, and suggest possible features.

- Similarly, AI-generated example snippets (some in UI, and some in `GoogleDriveService`) were used with necessary modifications.

- Last but not least, helping me write this README. But I assure you, it was mostly grammatical corrections and refining my terrible sentence structures (especially those last Google Cloud Project configuration steps). Other than that, it's all me. Pinky promise : )

**NOTE** : The comments that are added, they are added all by me, most even not refined by AI. I add comments usually for parts that I think I'll forget about later.

## Build it yourself

**NOTE:** Ensure you have flutter installed. If you don't have flutter installed then follow this [official install guide.](https://docs.flutter.dev/install)

1. Clone the source code:
    ```
    git clone https://github.com/zubairehmad/recall.git
    ```

2. Go to project's directory:
    ```
    cd recall/
    ```

3. Ensure the dependencies are installed:
    ```
    flutter pub get
    ```

4. You'll need to create a google cloud project to use google services (Google Sign-In and google drive api) from Recall. You can skip it if you plan not to use any google service (the Google Sign-In won't work). Anyways, the guide for creating google cloud project is below.

5. Run the app locally.
    ```
    # It runs in debug mode by defualt
    flutter run
    ```
    > Since this is an android app, you'll have to select an android device (e.g. emulator or your physical android phone by connecting via usb)


6. You can build a release apk:
    ```
    flutter build apk --release
    ```
    You can install this apk on your android device, or share with others.

> [!IMPORTANT]
> This command creates a release-mode APK, but it isn't properly configured for production distribution. Unless you've configured release signing, Flutter uses the debug keystore to sign the APK.
> 
> If you plan to publish Recall on the Google Play Store or distribute a properly signed production build, follow Flutter's official guide for [Building and releasing an Android app](https://docs.flutter.dev/deployment/android).

**NOTE:** The app's UI is designed with keeping standard Android screen sizes in mind. It might not look good on devices with larger screens like tablets.

### Creating a Google Cloud project for Recall

Since Recall uses Google Sign-In and Google Drive API for backup and restore, you'll have to create a google cloud project so that the google related services work correclty for your build. 

Now I suppose you are talented enough that you either already know this stuff or can annoy any LLM of your choice with your silly questions about this setup:

1. Create a new google cloud console project with any name of your choice.

2. Then go to [Google Auth Platform](https://console.cloud.google.com/auth/overview) and make sure your newly created project is selected. If prompted, click **Get Started**.

3. Type-in the information as you please (this is the one I used):
    - **App Name** : Recall (It better be it)
    - **User Support Email** : Your email address.
    - **Developer Contact Information** : Your email address. (Now ideally it should be mine, but ok, you can give your own mr. developer)
    - **Audience** : Select **External**.

4. After its done, go to **Audience** section click **Add users** (under the **Test users** section):
    - Add your email address along with any other email addresses through which you plan to sign-in to Google using your build.

5. Open [Google Drive API](https://console.cloud.google.com/apis/library/drive.googleapis.com) and click **Enable**.

6. Now open [Google Auth Platform -> Clients](https://console.cloud.google.com/auth/clients).

7. We need to create two OAuth clients, lets start with Android client. Click **Create Client** and select **Android**.

8. Provide the following information for the fields:
    - **Client name** : Doesn't really matter, give any name you like.
    - **Package name** : `com.zubair.recall` (If you have changed it, then provide the updated one)
    - **SHA-1 certificate fingerprint** : Your debug signing certificate's SHA-1 fingerprint.

    **Getting your SHA-1 Fingerprint (the ez way)**

    First, generate your debug keystore if it doesn't already exist:
    ```
    flutter build apk --debug
    ```

    Then navigate to `android` directory and run Gradle signing report:
    ```
    # Windows (PowerShell)
    .\gradlew.bat signingReport

    # Linux / macOS
    ./gradlew signingReport
    ```
    Look for the SHA1 value under the debug variant.

    Alternatively, check out [Google's official guide](https://developers.google.com/android/guides/client-auth).

    Note: The debug keystore is automatically generated when you build a debug version of your app, if it doesn't already exist.

9. Now create the second OAuth client. This time, select **Web application**.
    - **Client name** : Any name you like.
    - Leave everything else empty, and click **Create**.
    - Copy the client id you see (dw if window's closed, you can go to credentials page again and copy from there), we need it in the next step.

10. In the project's root folder, create a `.env` file with the following content:
    ```
    GOOGLE_SERVER_CLIENT_ID='{Paste the copied web client id here}'
    ```
    It should look something like this:
    ```
    GOOGLE_SERVER_CLIENT_ID='xxxxxx-xxxxxxxxx.apps.googleusercontent.com'
    ```
    **NOTE** :  The `.env` is already included in `.gitignore` so you don't accidentally commit it.

11. Finally, go to [Google Auth Platform -> Data Access](https://console.cloud.google.com/auth/scopes) and add the following scope:
    ```
    https://www.googleapis.com/auth/drive.appdata
    ```

And thats it, your google cloud project is now configured to be used with Recall.
