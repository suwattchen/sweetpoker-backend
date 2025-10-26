FROM node:20-alpine

WORKDIR /usr/src/app

COPY package.json package-lock.json* ./

RUN npm install --production || true

COPY . .

EXPOSE 3500

CMD ["node", "src/index.js"]
