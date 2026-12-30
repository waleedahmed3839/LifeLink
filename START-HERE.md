# LifeLink · Expo · Step 7

## 1. Pehle Android update build karein

Dono phones par Step 6 already chal rahi hai. Usi Windows PC aur usi Windows user se update build karein taa ke signing key same rahe. Pehle wali ZIP, app aur APK backup rakhna. App uninstall karne ki zaroorat nahi.

1. Puri Step 7 ZIP **naye folder** mein Extract All karein. Isay Step 6 ke andar merge na karein.
2. Folder mein **BUILD-LIFELINK.cmd** par double-click karein. Ye Flutter packages check karega aur Android APK build karega. Agar Flutter sirf Android Studio ke terminal mein available hai, neeche wali commands use karein.
3. Build ke baad folder khul jayega. File ka naam **app-debug.apk** hai. Dono phones mein yehi nayi file transfer karke Update choose karein. Agar signature error aaye to pehle confirm karein ke Step 6 wale PC aur usi key se build hua hai. Expo se pehle apni working app uninstall na karein.

~~~powershell
flutter pub get
flutter build apk --debug
~~~

Manual build ki file build\app\outputs\flutter-apk\app-debug.apk mein aayegi. Phone USB se connect karna build ke liye zaroori nahi hai. Alag se di hui prebuilt APK ka signing certificate is PC se different ho sakta hai. Woh fresh Android installation ke liye hai.

## 2. Firebase rules ek dafa update karein

LifeLink → Firestore → (default) → Rules kholein. Pehle published Step 6 rules ki copy rakh lein. Agar custom changes kiye hain to unko pehle merge karein. Nayi ZIP mein **firestore.rules** ka poora text aur alag Step 7 TXT bilkul ek jaise hain. In mein se ek ka poora text paste karke changes review karein aur Publish dabayein. Is se purane SOS, cancellation aur responder flows bhi chalte rahenge. Test mode use na karein.

Dono phones mein Step 6 wale hi verified accounts use karein. Phone A ka role user aur phone B ka responder rehne dein. Naya Firebase project, re-registration ya naya index banane ki zaroorat nahi.

## 3. Do minute ki rehearsal

| Kahan | Kya karna hai | Kya dikhana hai |
| --- | --- | --- |
| Dono phones | GPS aur Internet on. Ek hi jagah par rakhein. | Profile → Notifications → Phone alerts se opt in karke Test notification chala sakte hain. |
| Phone B | Profile → Responder dashboard → Go online. Screen khuli rakhein. | Nearby requests |
| Phone A | SOS → Road accident → Use my location → Review request → Confirm & save | Pending request |
| Phone B | Accept → Confirm acceptance | Your assignment |
| Phone A | SOS screen par Share live location dabayein aur screen khuli rakhein. | Har 12 seconds baad fresh GPS update ki koshish hoti hai. |
| Phone B | GPS time aur coordinates dekhein. Open Google Maps optional hai. | GPS ka waqt badalna chahiye. Agar ek hi jagah kharay hain to coordinates same reh sakte hain. |
| Phone A | Stop sharing | Last position request close hone tak rehti hai. |
| Phone B | Mark resolved → Yes, resolve | Phone A par Request resolved aur History mein record |

Agar nayi request list mein na aaye to Phone B par Refresh area dabayein. Nayi request ko 30 minutes mein accept karein. Demo ke baad har open request ko cancel ya resolve karein.

## 4. Extra demo

- **Medical ID** mein sample details save karein. Emergency QR par sirf woh fields select karein jo dikhani hain. Doosre phone ke camera ya scanner se QR parhein. Asal medical details, email ya personal number display na karein.
- **Personal safety** mein Timer → 1 min → Start timer. Android notification permission allow karein. I’m safe se end karein. Journey mein Track walking distance dabane se isi screen par GPS readings se approximate distance banta hai. Text a trip update manual SMS draft kholta hai. Timer kisi ko automatic message nahi bhejta.
- **Privacy & security** mein phone ka screen lock Medical ID aur QR ke liye enable kar sakte hain.
- **Community → Nearby community reports** mein Find nearby reports, issue select aur Review report. Test report dikhane ke baad delete karein. Koi personal details free text mein submit nahi hoti.
- **SOS → Help me choose a category** par "bike ki takkar hui" type karein. Category suggestion ko tap karke manually confirm karein.
- **Language** se English, Roman Urdu ya Urdu ke SMS drafts select karein. Menus English mein hain.
- **Admin dashboard** ke liye alag trusted teesra verified account banayein. Firestore → users → sahi UID aur email confirm karke sirf us account ka role string admin karein. Profile mein Admin dashboard khulega. Demo ke dono existing roles ko change na karein. Normal user Profile → Privacy & security → Apply as a responder se request bhej sakta hai. Approval se applicant ko asli responder access milta hai. Sirf apne test account ko approve karein. Admin role zaroorat khatam hone par hata dein.
- **Remote push** optional hai. Sender service ko alag se configure aur run karna hota hai. Agar waqt kam ho to isay off rakhein. Phone alerts aur do-phone demo ke liye sender ki zaroorat nahi.

LifeLink expo prototype hai. Emergency services ya ambulance dispatch connected nahi hai. Test sirf apne accounts ke saath karein.
