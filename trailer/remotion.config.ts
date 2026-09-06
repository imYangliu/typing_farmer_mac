import {existsSync} from 'node:fs';
import {Config} from '@remotion/cli/config';

// Reuse an installed browser binary in a separate headless profile; no user tabs are touched.
const chrome = process.env.REMOTION_BROWSER_EXECUTABLE ?? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
if (existsSync(chrome)) Config.setBrowserExecutable(chrome);
