import { createRemoteJWKSet, errors, jwtVerify } from 'jose';

export const APP_CLIENT_ID = 'litopys';
export const MCP_CLIENT_ID = 'litopys-mcp';
const BEARER_PREFIX = 'Bearer ';

export const issuerUrl = (baseUrl: string, clientId: string) => `${baseUrl}/${clientId}/`;

export function tokenVerifier(baseUrl: string, clientId: string) {
  const issuer = issuerUrl(baseUrl, clientId);
  const jwks = createRemoteJWKSet(new URL(`${issuer}jwks/`));

  return async (authorization: string) => {
    if (!authorization.startsWith(BEARER_PREFIX)) return false;
    try {
      await jwtVerify(authorization.slice(BEARER_PREFIX.length), jwks, {
        issuer,
        audience: clientId,
        algorithms: ['RS256'],
      });
      return true;
    } catch (error) {
      if (error instanceof errors.JOSEError) return false;
      throw error;
    }
  };
}
