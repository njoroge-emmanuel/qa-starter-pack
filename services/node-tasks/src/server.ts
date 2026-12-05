import { createApp } from './app';

const port = Number(process.env.PORT ?? 3001);
createApp().listen(port, () => {
  console.log(`Node Tasks API listening on http://localhost:${port}`);
});
