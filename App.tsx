import React from 'react';
import { SafeAreaView, StatusBar, StyleSheet, Text, View } from 'react-native';

export default function App() {
  return (
    <SafeAreaView style={styles.safe}>
      <StatusBar barStyle="dark-content" backgroundColor="#F4F7FC" />
      <View style={styles.container}>
        <View style={styles.logo}><Text style={styles.logoText}>B</Text></View>
        <Text style={styles.title}>Box</Text>
        <Text style={styles.subtitle}>مساحتك للتواصل والتنظيم في مكان واحد</Text>
        <View style={styles.card}>
          <Text style={styles.heading}>مرحباً بك</Text>
          <Text style={styles.body}>تم تجهيز مشروع Expo للاتصال عبر Expo Go.</Text>
          <Text style={styles.note}>الواجهة الكاملة وربط Supabase سيُستكملان داخل هذا المشروع.</Text>
        </View>
      </View>
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  safe: { flex: 1, backgroundColor: '#F4F7FC' },
  container: { flex: 1, alignItems: 'center', justifyContent: 'center', padding: 24 },
  logo: { width: 92, height: 92, borderRadius: 26, backgroundColor: '#17245C', alignItems: 'center', justifyContent: 'center', borderWidth: 2, borderColor: '#36B9F5' },
  logoText: { color: '#FFFFFF', fontSize: 48, fontWeight: '800' },
  title: { color: '#111B3F', fontSize: 34, fontWeight: '800', marginTop: 12 },
  subtitle: { color: '#71809F', fontSize: 14, marginTop: 8, textAlign: 'center', writingDirection: 'rtl' },
  card: { width: '100%', backgroundColor: '#FFFFFF', borderRadius: 26, padding: 24, marginTop: 34, borderWidth: 1, borderColor: '#E6ECF7' },
  heading: { color: '#111B3F', fontSize: 23, fontWeight: '800', textAlign: 'right', writingDirection: 'rtl' },
  body: { color: '#4C5B7B', fontSize: 15, textAlign: 'right', writingDirection: 'rtl', marginTop: 12 },
  note: { color: '#8490AD', fontSize: 12, textAlign: 'right', writingDirection: 'rtl', marginTop: 16 }
});