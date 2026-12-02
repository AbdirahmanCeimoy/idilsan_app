/**
 * Category service — thin because categories are mostly data.
 *
 * Rules:
 *   - Public can only see ACTIVE categories
 *   - Admin can see all (active + inactive) and create new ones
 *   - Slug must be unique
 */
import { ApiError } from '../utils/apiError';
import * as catDb from '../db/queries/category.queries';
import { CategoryType } from '../types/database';

function slugify(name: string): string {
  return name
    .toLowerCase()
    .trim()
    .replace(/[^a-z0-9\s-]/g, '')
    .replace(/\s+/g, '-')
    .replace(/-+/g, '-')
    .substring(0, 90);
}

export async function listPublic(type?: CategoryType) {
  return catDb.listCategories(type, true);
}

export async function listAll(type?: CategoryType) {
  return catDb.listCategories(type, false);
}

export async function getById(id: string) {
  const cat = await catDb.findCategoryById(id);
  if (!cat) throw ApiError.notFound('Category not found');
  return cat;
}

export interface CreateCategoryInput {
  name: string;
  type: CategoryType;
  icon?: string;
  description?: string;
  sortOrder?: number;
}

export async function createCategory(input: CreateCategoryInput) {
  const slug = slugify(input.name);
  if (!slug) throw ApiError.badRequest('Invalid category name');

  const existing = await catDb.findCategoryBySlug(slug);
  if (existing) throw ApiError.conflict(`Category "${slug}" already exists`);

  return catDb.createCategory({ ...input, slug });
}

export async function activate(id: string) {
  const cat = await catDb.setCategoryActive(id, true);
  if (!cat) throw ApiError.notFound('Category not found');
  return cat;
}

export async function deactivate(id: string) {
  const cat = await catDb.setCategoryActive(id, false);
  if (!cat) throw ApiError.notFound('Category not found');
  return cat;
}
