/**
 * Dev / ops helper: materialise (lock) the delivery plan for a date.
 *   pnpm --filter @worli/api exec tsx src/scripts/generate-plan.ts [YYYY-MM-DD]
 * Defaults to today (IST). Also invoked by the nightly cutoff job.
 */
import { generatePlanForDate } from "../modules/plan/plan.service.js";
import { toISTDate } from "../lib/time.js";

const date = process.argv[2] ?? toISTDate();

generatePlanForDate(date)
  .then((r) => {
    // eslint-disable-next-line no-console
    console.log(JSON.stringify(r));
    process.exit(0);
  })
  .catch((e) => {
    // eslint-disable-next-line no-console
    console.error(e);
    process.exit(1);
  });
