
FROM forthecommunity/flutter:3.50.0

WORKDIR /app

COPY . .

RUN flutter pub get

RUN flutter build apk --release
