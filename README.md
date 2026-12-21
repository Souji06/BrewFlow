# BrewFlow - Cafe Order Management
Windows setup (Flutter, Android Studio, Node.js, XAMPP, Postman required).
1. Start MySQL in XAMPP. Import database/schema.sql once using phpMyAdmin (http://localhost/phpmyadmin).
2. Open a terminal in backend: `copy .env.example .env`, `npm install`, `npm start`. Adjust database credentials if needed.
3. Import postman/BrewFlow.json into Postman. Run GET requests first; POST creates records. Use returned IDs for PUT/DELETE.
4. Open terminal in mobile. Run `flutter create --platforms=android .` to generate Android scaffolding, then `flutter pub get`. Ensure android/app/src/main/AndroidManifest.xml contains `<uses-permission android:name="android.permission.INTERNET"/>` directly inside manifest and add `android:usesCleartextTraffic="true"` to the application element (local development only).
5. Start an Android emulator and run `flutter run`. For a physical phone on the same Wi-Fi, run `flutter run --dart-define=API_URL=http://YOUR_PC_LAN_IP:3000/api` and allow port 3000 through Windows firewall.

## ERD
Categories (id PK) 1 --- N Products (id PK, category_id FK) 1 --- N Orders (id PK, product_id FK).
Each order represents one product and quantity. Price is captured at creation; only order status is editable. Completed orders count toward today's revenue. USD only. No authentication; local classroom demo only.

## Demo and submission
Create a category, add a product, create an order, mark it Completed, show dashboard revenue, edit a product, delete a test order. Capture real Postman and mobile screenshots. Upload source to GitHub (exclude .env, node_modules and build files). Prepare slides: title, Latin group names, introduction/problem/solution, architecture, ERD, code snippets, Postman screenshots, app screenshots, conclusion, source and video links. Record group presentation with faces and spoken names. Screenshots, video and links must be produced after running the project.
