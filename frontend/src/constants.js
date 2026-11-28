export const BASE_URL = import.meta.env.DEV ? "/api" : "";
export const PRODUCT_URL = `${BASE_URL}/products`;
export const USER_URL = `${BASE_URL}/users`;
export const ORDER_URL = `${BASE_URL}/orders`;
export const PAPYPAL_URL = `${BASE_URL}/config/paypal`;
