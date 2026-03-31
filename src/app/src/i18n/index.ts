import i18n from 'i18next';
import { initReactI18next } from 'react-i18next';
import LanguageDetector from 'i18next-browser-languagedetector';

// English
import enCommon from './locales/en/common.json';
import enLanding from './locales/en/landing.json';
import enArchitecture from './locales/en/architecture.json';
import enDocs from './locales/en/docs.json';
import enSecurity from './locales/en/security.json';
import enHost from './locales/en/host.json';
import enPricing from './locales/en/pricing.json';
import enTokenomics from './locales/en/tokenomics.json';
import enAuth from './locales/en/auth.json';

// Chinese
import zhCommon from './locales/zh/common.json';
import zhLanding from './locales/zh/landing.json';
import zhArchitecture from './locales/zh/architecture.json';
import zhDocs from './locales/zh/docs.json';
import zhSecurity from './locales/zh/security.json';
import zhHost from './locales/zh/host.json';
import zhPricing from './locales/zh/pricing.json';
import zhTokenomics from './locales/zh/tokenomics.json';
import zhAuth from './locales/zh/auth.json';

// Japanese
import jaCommon from './locales/ja/common.json';
import jaLanding from './locales/ja/landing.json';
import jaArchitecture from './locales/ja/architecture.json';
import jaDocs from './locales/ja/docs.json';
import jaSecurity from './locales/ja/security.json';
import jaHost from './locales/ja/host.json';
import jaPricing from './locales/ja/pricing.json';
import jaTokenomics from './locales/ja/tokenomics.json';
import jaAuth from './locales/ja/auth.json';

// Korean
import koCommon from './locales/ko/common.json';
import koLanding from './locales/ko/landing.json';
import koArchitecture from './locales/ko/architecture.json';
import koDocs from './locales/ko/docs.json';
import koSecurity from './locales/ko/security.json';
import koHost from './locales/ko/host.json';
import koPricing from './locales/ko/pricing.json';
import koTokenomics from './locales/ko/tokenomics.json';
import koAuth from './locales/ko/auth.json';

// French
import frCommon from './locales/fr/common.json';
import frLanding from './locales/fr/landing.json';
import frArchitecture from './locales/fr/architecture.json';
import frDocs from './locales/fr/docs.json';
import frSecurity from './locales/fr/security.json';
import frHost from './locales/fr/host.json';
import frPricing from './locales/fr/pricing.json';
import frTokenomics from './locales/fr/tokenomics.json';
import frAuth from './locales/fr/auth.json';

// German
import deCommon from './locales/de/common.json';
import deLanding from './locales/de/landing.json';
import deArchitecture from './locales/de/architecture.json';
import deDocs from './locales/de/docs.json';
import deSecurity from './locales/de/security.json';
import deHost from './locales/de/host.json';
import dePricing from './locales/de/pricing.json';
import deTokenomics from './locales/de/tokenomics.json';
import deAuth from './locales/de/auth.json';

// Spanish
import esCommon from './locales/es/common.json';
import esLanding from './locales/es/landing.json';
import esArchitecture from './locales/es/architecture.json';
import esDocs from './locales/es/docs.json';
import esSecurity from './locales/es/security.json';
import esHost from './locales/es/host.json';
import esPricing from './locales/es/pricing.json';
import esTokenomics from './locales/es/tokenomics.json';
import esAuth from './locales/es/auth.json';

// Russian
import ruCommon from './locales/ru/common.json';
import ruLanding from './locales/ru/landing.json';
import ruArchitecture from './locales/ru/architecture.json';
import ruDocs from './locales/ru/docs.json';
import ruSecurity from './locales/ru/security.json';
import ruHost from './locales/ru/host.json';
import ruPricing from './locales/ru/pricing.json';
import ruTokenomics from './locales/ru/tokenomics.json';
import ruAuth from './locales/ru/auth.json';

// Portuguese
import ptCommon from './locales/pt/common.json';
import ptLanding from './locales/pt/landing.json';
import ptArchitecture from './locales/pt/architecture.json';
import ptDocs from './locales/pt/docs.json';
import ptSecurity from './locales/pt/security.json';
import ptHost from './locales/pt/host.json';
import ptPricing from './locales/pt/pricing.json';
import ptTokenomics from './locales/pt/tokenomics.json';
import ptAuth from './locales/pt/auth.json';

// Arabic
import arCommon from './locales/ar/common.json';
import arLanding from './locales/ar/landing.json';
import arArchitecture from './locales/ar/architecture.json';
import arDocs from './locales/ar/docs.json';
import arSecurity from './locales/ar/security.json';
import arHost from './locales/ar/host.json';
import arPricing from './locales/ar/pricing.json';
import arTokenomics from './locales/ar/tokenomics.json';
import arAuth from './locales/ar/auth.json';

const resources = {
  en: {
    common: enCommon,
    landing: enLanding,
    architecture: enArchitecture,
    docs: enDocs,
    security: enSecurity,
    host: enHost,
    pricing: enPricing,
    tokenomics: enTokenomics,
    auth: enAuth,
  },
  zh: {
    common: zhCommon,
    landing: zhLanding,
    architecture: zhArchitecture,
    docs: zhDocs,
    security: zhSecurity,
    host: zhHost,
    pricing: zhPricing,
    tokenomics: zhTokenomics,
    auth: zhAuth,
  },
  ja: {
    common: jaCommon,
    landing: jaLanding,
    architecture: jaArchitecture,
    docs: jaDocs,
    security: jaSecurity,
    host: jaHost,
    pricing: jaPricing,
    tokenomics: jaTokenomics,
    auth: jaAuth,
  },
  ko: {
    common: koCommon,
    landing: koLanding,
    architecture: koArchitecture,
    docs: koDocs,
    security: koSecurity,
    host: koHost,
    pricing: koPricing,
    tokenomics: koTokenomics,
    auth: koAuth,
  },
  fr: {
    common: frCommon,
    landing: frLanding,
    architecture: frArchitecture,
    docs: frDocs,
    security: frSecurity,
    host: frHost,
    pricing: frPricing,
    tokenomics: frTokenomics,
    auth: frAuth,
  },
  de: {
    common: deCommon,
    landing: deLanding,
    architecture: deArchitecture,
    docs: deDocs,
    security: deSecurity,
    host: deHost,
    pricing: dePricing,
    tokenomics: deTokenomics,
    auth: deAuth,
  },
  es: {
    common: esCommon,
    landing: esLanding,
    architecture: esArchitecture,
    docs: esDocs,
    security: esSecurity,
    host: esHost,
    pricing: esPricing,
    tokenomics: esTokenomics,
    auth: esAuth,
  },
  ru: {
    common: ruCommon,
    landing: ruLanding,
    architecture: ruArchitecture,
    docs: ruDocs,
    security: ruSecurity,
    host: ruHost,
    pricing: ruPricing,
    tokenomics: ruTokenomics,
    auth: ruAuth,
  },
  pt: {
    common: ptCommon,
    landing: ptLanding,
    architecture: ptArchitecture,
    docs: ptDocs,
    security: ptSecurity,
    host: ptHost,
    pricing: ptPricing,
    tokenomics: ptTokenomics,
    auth: ptAuth,
  },
  ar: {
    common: arCommon,
    landing: arLanding,
    architecture: arArchitecture,
    docs: arDocs,
    security: arSecurity,
    host: arHost,
    pricing: arPricing,
    tokenomics: arTokenomics,
    auth: arAuth,
  },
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
