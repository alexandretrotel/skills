import { useState } from "react";

type AccordionItemData = { title: string; content: React.ReactNode };

type Props = {
  data: AccordionItemData[];
  openClassName?: string;
  closedClassName?: string;
  className?: string;
};

export default function Accordion({ data, openClassName, closedClassName, className }: Props) {
  const [openIndex, setOpenIndex] = useState<number | null>(null);

  return (
    <div className={`rounded-lg border border-gray-200 ${className}`}>
      {data.map((item, i) => {
        const isOpen = openIndex === i;
        return (
          <div key={item.title} className={isOpen ? openClassName : closedClassName}>
            <div
              className="flex cursor-pointer items-center justify-between px-4 py-3 font-medium outline-none"
              onClick={() => setOpenIndex(isOpen ? null : i)}
            >
              {item.title}
              <span className={isOpen ? "rotate-180" : ""}>▾</span>
            </div>
            {isOpen && <div className="px-4 pb-4 text-sm text-gray-600">{item.content}</div>}
          </div>
        );
      })}
    </div>
  );
}
