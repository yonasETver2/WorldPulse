
import { Router } from 'express';
import { z } from 'zod';

import { pool } from '../db.js';

const router = Router();

const schema = z.object({
  q: z.string().trim().max(200).optional(),
  category: z.string().trim().max(60).optional(),
  country: z.string().trim().length(2).optional(),
  language: z.string().trim().max(12).optional(),
  sourceId: z.string().uuid().optional(),
  from: z.string().datetime().optional(),
  to: z.string().datetime().optional(),
  sort: z.enum(['latest', 'oldest']).default('latest'),
  limit: z.coerce.number().int().min(1).max(50).default(20),
  offset: z.coerce.number().int().min(0).max(10000).default(0),
});

router.get('/', async (req, res, next) => {
  const parsed = schema.safeParse(req.query);

  if (!parsed.success) {
    return res.status(400).json({
      error: {
        code: 'INVALID_FILTERS',
        message: 'One or more filters are invalid.',
      },
    });
  }

  const filters = parsed.data;
  const values = [];
  const where = [`a.status = 'published'`];

  function addFilter(sql, value) {
    values.push(value);
    where.push(sql.replace('?', `$${values.length}`));
  }

  if (filters.q) {
    values.push(filters.q);

    where.push(
      `(a.title ILIKE '%' || $${values.length} || '%'
        OR COALESCE(a.summary, '') ILIKE '%' || $${values.length} || '%')`,
    );
  }

  if (filters.category) {
    addFilter('LOWER(a.category) = LOWER(?)', filters.category);
  }

  if (filters.country) {
    addFilter('a.country_code = ?', filters.country.toUpperCase());
  }

  if (filters.language) {
    addFilter('a.language_code = ?', filters.language);
  }

  if (filters.sourceId) {
    addFilter('a.source_id = ?', filters.sourceId);
  }

  if (filters.from) {
    addFilter('a.published_at >= ?', filters.from);
  }

  if (filters.to) {
    addFilter('a.published_at <= ?', filters.to);
  }

  values.push(filters.limit);
  const limitPosition = values.length;

  values.push(filters.offset);
  const offsetPosition = values.length;

  const order = filters.sort === 'oldest' ? 'ASC' : 'DESC';

  try {
    const result = await pool.query(
      `SELECT
         a.id,
         a.title,
         a.summary,
         a.canonical_url,
         a.image_url,
         a.author,
         a.language_code,
         a.category,
         a.country_code,
         a.city,
         a.published_at,
         s.name AS source_name,
         s.website_url AS source_url
       FROM articles a
       LEFT JOIN sources s ON s.id = a.source_id
       WHERE ${where.join(' AND ')}
       ORDER BY a.published_at ${order} NULLS LAST
       LIMIT $${limitPosition}
       OFFSET $${offsetPosition}`,
      values,
    );

    return res.json({
      data: result.rows,
      meta: {
        limit: filters.limit,
        offset: filters.offset,
        hasMore: result.rows.length === filters.limit,
      },
    });
  } catch (error) {
    next(error);
  }
});

router.get('/:id', async (req, res, next) => {
  try {
    const result = await pool.query(
      `SELECT
         a.*,
         s.name AS source_name,
         s.website_url AS source_url
       FROM articles a
       LEFT JOIN sources s ON s.id = a.source_id
       WHERE a.id = $1
         AND a.status = 'published'`,
      [req.params.id],
    );

    if (!result.rowCount) {
      return res.status(404).json({
        error: {
          code: 'NOT_FOUND',
          message: 'Story not found.',
        },
      });
    }

    return res.json({
      data: result.rows[0],
    });
  } catch (error) {
    next(error);
  }
});

export default router;
