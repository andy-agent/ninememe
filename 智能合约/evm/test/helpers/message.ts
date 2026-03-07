import { concat, getBytes, hexlify, keccak256, toBeHex, zeroPadValue } from "ethers";

export const MESSAGE_LENGTH = 253;

export type BridgeMessage = {
  nonce: bigint;
  sourceChain: number;
  destChain: number;
  sender: string;
  recipient: string;
  amount: bigint;
  payloadHash: string;
  timestamp: bigint;
  signature: string;
  bitmap: string;
};

export function bitCount(bitmapHex: string): number {
  const bytes = getBytes(bitmapHex);
  let count = 0;
  for (const byte of bytes) {
    let value = byte;
    while (value > 0) {
      count += value & 1;
      value >>= 1;
    }
  }
  return count;
}

export function defaultPayloadHash(payload: string): string {
  return keccak256(payload);
}

export function encodeMessage(message: BridgeMessage): string {
  const nonce = zeroPadValue(toBeHex(message.nonce), 8);
  const sourceChain = zeroPadValue(toBeHex(message.sourceChain), 4);
  const destChain = zeroPadValue(toBeHex(message.destChain), 4);
  const sender = zeroPadValue(message.sender, 32);
  const recipient = zeroPadValue(message.recipient, 32);
  const amount = zeroPadValue(toBeHex(message.amount), 32);
  const payloadHash = zeroPadValue(message.payloadHash, 32);
  const timestamp = zeroPadValue(toBeHex(message.timestamp), 8);
  const signature = zeroPadValue(message.signature, 96);
  const bitmap = zeroPadValue(message.bitmap, 5);

  const encoded = hexlify(concat([nonce, sourceChain, destChain, sender, recipient, amount, payloadHash, timestamp, signature, bitmap]));
  if ((encoded.length - 2) / 2 !== MESSAGE_LENGTH) {
    throw new Error(`Message length must be ${MESSAGE_LENGTH} bytes`);
  }
  return encoded;
}
