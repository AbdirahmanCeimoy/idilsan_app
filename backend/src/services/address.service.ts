/**
 * Address service — delivery address business rules.
 *
 * Rules:
 *   - Max 10 addresses per user (prevent abuse)
 *   - First address is automatically the default
 *   - Only one default at a time (enforced by setAsDefault transaction)
 *   - Users can only touch their own addresses
 */
import { ApiError } from '../utils/apiError';
import * as addressDb from '../db/queries/address.queries';
import { Address } from '../types/database';

const MAX_ADDRESSES = 10;

export interface CreateAddressInput {
  label: string;
  city: string;
  district?: string;
  street?: string;
  landmark?: string;
  latitude?: number;
  longitude?: number;
}

export async function create(
  userId: string,
  input: CreateAddressInput
): Promise<Address> {
  const count = await addressDb.countUserAddresses(userId);
  if (count >= MAX_ADDRESSES) {
    throw ApiError.badRequest(
      `You already have ${MAX_ADDRESSES} addresses — delete one first`
    );
  }

  // The first address is automatically the default
  const isFirst = count === 0;
  return addressDb.createAddress({
    userId,
    ...input,
    isDefault: isFirst,
  });
}

export async function listMine(userId: string): Promise<Address[]> {
  return addressDb.listUserAddresses(userId);
}

async function requireOwnership(userId: string, id: string) {
  const addr = await addressDb.findAddressById(id);
  if (!addr) throw ApiError.notFound('Address not found');
  if (addr.user_id !== userId) {
    throw ApiError.forbidden('You do not own this address');
  }
  return addr;
}

export async function getOne(userId: string, id: string): Promise<Address> {
  return requireOwnership(userId, id);
}

export interface UpdateAddressInput {
  label?: string;
  city?: string;
  district?: string | null;
  street?: string | null;
  landmark?: string | null;
  latitude?: number | null;
  longitude?: number | null;
}

export async function update(
  userId: string,
  id: string,
  input: UpdateAddressInput
): Promise<Address> {
  await requireOwnership(userId, id);
  const updated = await addressDb.updateAddress(id, input);
  if (!updated) throw ApiError.internal('Update failed');
  return updated;
}

export async function remove(userId: string, id: string): Promise<void> {
  const addr = await requireOwnership(userId, id);
  await addressDb.deleteAddress(id);

  // If we deleted the default, promote the most recent remaining to default
  if (addr.is_default) {
    const remaining = await addressDb.listUserAddresses(userId);
    if (remaining.length > 0) {
      await addressDb.setAsDefault(userId, remaining[0].id);
    }
  }
}

export async function setDefault(
  userId: string,
  id: string
): Promise<Address> {
  await requireOwnership(userId, id);
  const result = await addressDb.setAsDefault(userId, id);
  if (!result) throw ApiError.internal('Failed to set default');
  return result;
}
