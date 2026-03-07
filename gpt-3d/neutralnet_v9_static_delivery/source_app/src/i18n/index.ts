import i18n from 'i18next';
import { initReactI18next } from 'react-i18next';
import LanguageDetector from 'i18next-browser-languagedetector';

import zhCommon from './locales/zh/common.json';
import zhLanding from './locales/zh/landing.json';
import enCommon from './locales/en/common.json';
import enLanding from './locales/en/landing.json';

const resources = {
  zh: {
    common: zhCommon,
    landing: zhLanding,
  },
  en: {
    common: enCommon,
    landing: enLanding,
  }
};

i18n
  .use(LanguageDetector)
  .use(initReactI18next)
  .init({
    resources,
    fallbackLng: 'en',
    defaultNS: 'common',
    interpolation: {
      escapeValue: false
    },
    detection: {
      order: ['localStorage', 'navigator', 'htmlTag'],
      caches: ['localStorage']
    }
  });

export default i18n;
