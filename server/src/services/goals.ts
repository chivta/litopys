import { asc } from 'drizzle-orm';
import type { z } from 'zod';
import type { Context } from '../context.ts';
import type { dailyGoalInput } from '../inputs.ts';
import { dailyGoal, yearlyGoals } from '../schema.ts';

export const DAILY_GOAL_ID = 1;

export function getDailyGoal({ db }: Context) {
  return db.select({ condition: dailyGoal.condition, target: dailyGoal.target }).from(dailyGoal).get() ?? null;
}

export function getGoals(ctx: Context) {
  return { daily: getDailyGoal(ctx), yearly: ctx.db.select().from(yearlyGoals).orderBy(asc(yearlyGoals.year)).all() };
}

export function setDailyGoal(ctx: Context, goal: z.infer<typeof dailyGoalInput>) {
  if (goal) {
    ctx.db
      .insert(dailyGoal)
      .values({ id: DAILY_GOAL_ID, ...goal })
      .onConflictDoUpdate({ target: dailyGoal.id, set: goal })
      .run();
  } else {
    ctx.db.delete(dailyGoal).run();
  }
  return getGoals(ctx);
}

export function setYearlyGoal(ctx: Context, year: number, target: number) {
  ctx.db.insert(yearlyGoals).values({ year, target }).onConflictDoUpdate({ target: yearlyGoals.year, set: { target } }).run();
  return getGoals(ctx);
}
