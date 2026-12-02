import Accordion from "@/components/accordion";
import { Button } from "@/components/button";
import { Card } from "@/components/card";

const faq = [
  { title: "What is the refund policy?", content: "30 days, no questions asked." },
  { title: "Do you ship abroad?", content: "Yes, to 40 countries." },
];

export function App() {
  return (
    <main className="mx-auto max-w-xl space-y-6 p-8">
      <Card title="FAQ" description="Common questions" footer={<Button variant="ghost">Contact us</Button>}>
        <Accordion data={faq} openClassName="bg-gray-50" className="mt-2" />
      </Card>
      <Button onClick={() => alert("subscribed")} className="w-full">
        Subscribe
      </Button>
    </main>
  );
}
