/**
 * Validation middleware — validates req.body / req.query / req.params
 * against a Zod schema.
 *
 * Usage:
 *   const schema = z.object({ phone: z.string().min(9) });
 *   router.post('/register', validate(schema), controller.register);
 */
import { Request, Response, NextFunction } from 'express';
import { ZodSchema } from 'zod';

type Source = 'body' | 'query' | 'params';

export function validate(schema: ZodSchema, source: Source = 'body') {
  return (req: Request, _res: Response, next: NextFunction): void => {
    const data = req[source];
    const parsed = schema.safeParse(data);

    if (!parsed.success) {
      next(parsed.error);
      return;
    }

    // Replace with parsed+typed data
    (req as unknown as Record<Source, unknown>)[source] = parsed.data;
    next();
  };
}
