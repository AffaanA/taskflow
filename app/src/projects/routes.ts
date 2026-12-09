import { Router, type Response } from 'express';
import { z } from 'zod';
import { pool } from '../db';
import { requireAuth } from '../auth/middleware';
import type { TokenPayload } from '../auth/tokens';

const idSchema = z.string().uuid();
const projectSchema = z.object({ name: z.string().trim().min(1).max(200) });
const createTaskSchema = z.object({ title: z.string().trim().min(1).max(500) });
const updateTaskSchema = z
  .object({
    title: z.string().trim().min(1).max(500).optional(),
    status: z.enum(['todo', 'in_progress', 'done']).optional(),
  })
  .refine((d) => d.title !== undefined || d.status !== undefined, {
    message: 'Provide title or status',
  });

function currentUserId(res: Response): string {
  return (res.locals.user as TokenPayload).sub;
}

// Returns the id if valid; otherwise sends 400 and returns null
function parseId(value: string, res: Response): string | null {
  const parsed = idSchema.safeParse(value);
  if (!parsed.success) {
    res.status(400).json({ error: 'Invalid id' });
    return null;
  }
  return parsed.data;
}

async function userOwnsProject(projectId: string, userId: string): Promise<boolean> {
  const result = await pool.query('SELECT 1 FROM projects WHERE id = $1 AND owner_id = $2', [
    projectId,
    userId,
  ]);
  return result.rowCount === 1;
}

// ---------- /projects ----------
export const projectsRouter = Router();
projectsRouter.use(requireAuth);

projectsRouter.get('/', async (_req, res) => {
  const result = await pool.query(
    'SELECT id, name, created_at FROM projects WHERE owner_id = $1 ORDER BY created_at DESC',
    [currentUserId(res)],
  );
  res.json(result.rows);
});

projectsRouter.post('/', async (req, res) => {
  const parsed = projectSchema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: 'Invalid input', details: parsed.error.issues });
    return;
  }
  const result = await pool.query(
    'INSERT INTO projects (owner_id, name) VALUES ($1, $2) RETURNING id, name, created_at',
    [currentUserId(res), parsed.data.name],
  );
  res.status(201).json(result.rows[0]);
});

projectsRouter.get('/:id', async (req, res) => {
  const id = parseId(req.params.id, res);
  if (!id) return;
  const result = await pool.query(
    'SELECT id, name, created_at FROM projects WHERE id = $1 AND owner_id = $2',
    [id, currentUserId(res)],
  );
  if (result.rowCount === 0) {
    res.status(404).json({ error: 'Project not found' });
    return;
  }
  res.json(result.rows[0]);
});

projectsRouter.delete('/:id', async (req, res) => {
  const id = parseId(req.params.id, res);
  if (!id) return;
  const result = await pool.query('DELETE FROM projects WHERE id = $1 AND owner_id = $2', [
    id,
    currentUserId(res),
  ]);
  if (result.rowCount === 0) {
    res.status(404).json({ error: 'Project not found' });
    return;
  }
  res.status(204).end();
});

projectsRouter.get('/:id/tasks', async (req, res) => {
  const id = parseId(req.params.id, res);
  if (!id) return;
  if (!(await userOwnsProject(id, currentUserId(res)))) {
    res.status(404).json({ error: 'Project not found' });
    return;
  }
  const result = await pool.query(
    'SELECT id, title, status, created_at, updated_at FROM tasks WHERE project_id = $1 ORDER BY created_at',
    [id],
  );
  res.json(result.rows);
});

projectsRouter.post('/:id/tasks', async (req, res) => {
  const id = parseId(req.params.id, res);
  if (!id) return;
  const parsed = createTaskSchema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: 'Invalid input', details: parsed.error.issues });
    return;
  }
  if (!(await userOwnsProject(id, currentUserId(res)))) {
    res.status(404).json({ error: 'Project not found' });
    return;
  }
  const result = await pool.query(
    'INSERT INTO tasks (project_id, title) VALUES ($1, $2) RETURNING id, title, status, created_at, updated_at',
    [id, parsed.data.title],
  );
  res.status(201).json(result.rows[0]);
});

// ---------- /tasks ----------
export const tasksRouter = Router();
tasksRouter.use(requireAuth);

tasksRouter.patch('/:id', async (req, res) => {
  const id = parseId(req.params.id, res);
  if (!id) return;
  const parsed = updateTaskSchema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: 'Invalid input', details: parsed.error.issues });
    return;
  }
  // Only updates the task if it belongs to a project owned by this user
  const result = await pool.query(
    `UPDATE tasks t
        SET title = COALESCE($1, t.title),
            status = COALESCE($2, t.status),
            updated_at = now()
       FROM projects p
      WHERE t.id = $3 AND t.project_id = p.id AND p.owner_id = $4
  RETURNING t.id, t.project_id, t.title, t.status, t.created_at, t.updated_at`,
    [parsed.data.title ?? null, parsed.data.status ?? null, id, currentUserId(res)],
  );
  if (result.rowCount === 0) {
    res.status(404).json({ error: 'Task not found' });
    return;
  }
  res.json(result.rows[0]);
});

tasksRouter.delete('/:id', async (req, res) => {
  const id = parseId(req.params.id, res);
  if (!id) return;
  const result = await pool.query(
    `DELETE FROM tasks t USING projects p
      WHERE t.id = $1 AND t.project_id = p.id AND p.owner_id = $2`,
    [id, currentUserId(res)],
  );
  if (result.rowCount === 0) {
    res.status(404).json({ error: 'Task not found' });
    return;
  }
  res.status(204).end();
});
